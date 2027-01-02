#!/usr/bin/env ruby
# frozen_string_literal: true

require "digest"
require "json"
require "net/http"
require "optparse"
require "uri"

DEFAULT_FORMULA_DIR = "Formula"
DEFAULT_VERSIONS_DIR = ".github/versions"

OS_PATTERNS = {
  "darwin" => /(?:darwin|macos|mac-osx|osx)/i,
  "linux" => /linux/i,
}.freeze

ARCH_PATTERNS = {
  "arm64" => /(?:arm64|aarch64)/i,
  "amd64" => /(?:amd64|x86_64|x64|x86-64)/i,
}.freeze

OS_SCOPE_NAMES = %w[darwin linux].freeze
ARCH_SCOPE_NAMES = %w[arm64 amd64].freeze

IGNORED_ASSET_EXTENSIONS = /\.(?:sig|asc|sha256|sha512|txt|json)\z/i

class UpdateError < StandardError; end

Result = Struct.new(:name, :status, :version, :changed, :url_count, :sha_count)

class FormulaUpdater
  attr_reader :formula_path, :versions_dir, :token, :formula_name

  def initialize(formula_path:, versions_dir:, token:)
    @formula_path = formula_path
    @versions_dir = versions_dir
    @token = token
    @formula_name = File.basename(formula_path, ".rb")
    @repo = nil
    @digest_cache = {}
  end

  def run(requested_version: nil, latest: false)
    original_formula = File.read(formula_path)
    unless has_release_urls?(original_formula)
      puts "#{formula_name}: skipped (no GitHub release asset URLs)"
      return Result.new(formula_name, :skipped, nil, false, 0, 0)
    end

    @repo = repository_from(original_formula)
    raise UpdateError, "#{formula_name}: cannot determine GitHub repository from homepage" unless @repo

    target_version = requested_version.to_s.strip
    target_version = target_version.empty? ? nil : normalize_version(target_version)

    if latest
      release = fetch_latest_release
      target_version = normalize_version(release.fetch("tag_name"))
    elsif target_version
      release = fetch_release(target_version)
    else
      target_version = formula_version(original_formula) || version_from_file
      if target_version
        target_version = normalize_version(target_version)
        release = fetch_release(target_version)
      else
        release = fetch_latest_release
        target_version = normalize_version(release.fetch("tag_name"))
      end
    end

    updated_formula, url_count, sha_count = update_downloads(original_formula, release, target_version)
    updated_formula = replace_version_stanza(updated_formula, target_version)

    formula_changed = updated_formula != original_formula
    File.write(formula_path, updated_formula) if formula_changed

    version_file_changed = write_version_file(target_version)
    changed = formula_changed || version_file_changed

    puts "#{formula_name} #{target_version}: #{url_count} URL(s), #{sha_count} SHA-256 value(s) checked"
    puts(changed ? "  updated" : "  already up to date")

    Result.new(formula_name, :updated, target_version, changed, url_count, sha_count)
  end

  private

  def version_file_path
    File.join(versions_dir, formula_name)
  end

  def release_url_prefix
    "https://github.com/#{@repo}/releases/download/"
  end

  def has_release_urls?(content)
    content.match?(/^\s*url\s+["']https:\/\/github\.com\/[^\/"']+\/[^\/"']+\/releases\/download\//)
  end

  def repository_from(content)
    homepage = content.match(
      /^\s*homepage\s+["']https?:\/\/github\.com\/([^\/"']+)\/([^\/"']+)["']/,
    )
    if homepage
      return "#{homepage[1]}/#{homepage[2].sub(/\.git\z/, "")}"
    end

    release_url = content.match(
      /^\s*url\s+["']https?:\/\/github\.com\/([^\/"']+)\/([^\/"']+)\/releases\/download\//,
    )
    return "#{release_url[1]}/#{release_url[2]}" if release_url

    nil
  end

  def formula_version(content)
    match = content.match(/^  version\s+["']([^"']+)["']/)
    match && match[1]
  end

  def version_from_file
    return nil unless File.file?(version_file_path)

    File.readlines(version_file_path).map(&:strip).find do |line|
      !line.empty? && !line.start_with?("#")
    end
  end

  def normalize_version(version)
    value = version.to_s.strip.sub(/\Av/i, "")
    raise UpdateError, "Empty version" if value.empty?

    unless value.match?(/\A[0-9]+(?:\.[0-9]+)*(?:[-+][0-9A-Za-z.-]+)?\z/)
      raise UpdateError, "Invalid version #{version.inspect}; expected e.g. 0.1.6 or v0.1.6"
    end

    value
  end

  def write_version_file(version)
    return false if versions_dir.nil? || versions_dir.empty?

    new_content = "#{version}\n"
    old_content = File.file?(version_file_path) ? File.read(version_file_path) : nil
    return false if old_content == new_content

    File.write(version_file_path, new_content)
    true
  end

  def fetch_release(version)
    tags = ["v#{version}", version].uniq
    tags.each do |tag|
      release = fetch_json("/releases/tags/#{escape_path_segment(tag)}")
      return release if release
    end

    raise UpdateError, "No GitHub release found for version #{version} " \
                       "(tried tags: #{tags.join(', ')})"
  end

  def fetch_latest_release
    release = fetch_json("/releases/latest")
    raise UpdateError, "No latest GitHub release found for #{@repo}" unless release

    release
  end

  def fetch_json(path)
    url = "https://api.github.com/repos/#{@repo}#{path}"
    response = github_get(url)
    return nil if response.code == "404"

    unless response.is_a?(Net::HTTPSuccess)
      body = response.body.to_s[0, 300]
      raise UpdateError, "GitHub API returned HTTP #{response.code} for #{url}: #{body}"
    end

    JSON.parse(response.body)
  end

  def github_get(url)
    uri = URI.parse(url)
    request = Net::HTTP::Get.new(uri)
    request["Accept"] = "application/vnd.github+json"
    request["User-Agent"] = "qpromax-tap-formula-updater"
    request["X-GitHub-Api-Version"] = "2022-11-28"
    if token && !token.empty? && github_host?(uri)
      request["Authorization"] = "Bearer #{token}"
    end

    Net::HTTP.start(
      uri.host,
      uri.port,
      use_ssl: uri.scheme == "https",
      open_timeout: 30,
      read_timeout: 120,
    ) { |http| http.request(request) }
  end

  def github_host?(uri)
    ["api.github.com", "github.com"].include?(uri.host)
  end

  def escape_path_segment(value)
    URI.encode_www_form_component(value).gsub("+", "%20")
  end

  def platform_key(filename)
    os = OS_PATTERNS.find { |_name, pattern| pattern.match?(filename) }
    arch = ARCH_PATTERNS.find { |_name, pattern| pattern.match?(filename) }
    return nil unless os && arch

    [os.first, arch.first]
  end

  def release_assets(release)
    assets = []
    release.fetch("assets", []).each do |asset|
      name = asset["name"].to_s
      next if name.match?(IGNORED_ASSET_EXTENSIONS)

      assets << asset
    end
    assets
  end

  def choose_asset(matches, key)
    return matches.first if matches.length == 1

    tar_gz_matches = matches.select { |asset| asset["name"].to_s.match?(/\.tar\.gz\z/i) }
    return tar_gz_matches.first if tar_gz_matches.length == 1

    names = matches.map { |asset| asset["name"] }.join(", ")
    raise UpdateError, "Release has multiple assets for #{key.join('/')}: #{names}"
  end

  def asset_for_url(assets, old_url, target_version, context_key)
    filename = File.basename(URI.parse(old_url).path.to_s)
    old_filename_key = platform_key(filename)
    candidate_keys = [context_key, old_filename_key].compact.uniq

    candidate_keys.each do |key|
      matches = assets.select { |asset| platform_key(asset["name"].to_s) == key }
      return choose_asset(matches, key) unless matches.empty?
    end

    return assets.first if assets.length == 1

    old_version = old_url[/\/releases\/download\/v?([^\/]+)\//, 1]
    if old_version
      candidate = filename.sub(old_version, target_version)
      asset = assets.find { |item| item["name"].to_s == candidate }
      return asset if asset
    end

    if candidate_keys.any?
      names = candidate_keys.map { |key| key.join("/") }.join(" or ")
      raise UpdateError, "Release has no asset for #{names} (referenced by #{filename})"
    end

    raise UpdateError, "Cannot determine which release asset corresponds to #{old_url}"
  end

  def block_scope_name(line)
    case line
    when /^\s*on_macos\s+do\b/ then "darwin"
    when /^\s*on_linux\s+do\b/ then "linux"
    when /^\s*on_arm\s+do\b/ then "arm64"
    when /^\s*on_intel\s+do\b/ then "amd64"
    when /^\s*if\s+OS\.mac\?/ then "darwin"
    when /^\s*if\s+OS\.linux\?/ then "linux"
    when /^\s*if\s+Hardware::CPU\.arm\?/ then "arm64"
    when /^\s*if\s+Hardware::CPU\.intel\?/ then "amd64"
    end
  end

  def platform_context(scopes)
    os_scope = scopes.reverse.find { |scope| OS_SCOPE_NAMES.include?(scope[:name]) }
    arch_scope = scopes.reverse.find { |scope| ARCH_SCOPE_NAMES.include?(scope[:name]) }
    return nil unless os_scope && arch_scope

    [os_scope[:name], arch_scope[:name]]
  end

  def conflicting_arch_dependency?(lines, arch_scope, context_arch)
    index = arch_scope[:start] + 1
    while index < lines.length
      line = lines[index]
      break if !line.strip.empty? && line[/\A */].length <= arch_scope[:indent]

      match = line.match(/^\s*depends_on\s+arch:\s*:(arm64|x86_64)\b/)
      if match
        required_arch = match[1] == "x86_64" ? "amd64" : "arm64"
        return true if required_arch != context_arch
      end
      index += 1
    end
    false
  end

  def update_downloads(content, release, target_version)
    assets = release_assets(release)
    lines = content.lines
    url_count = 0
    sha_count = 0
    index = 0
    scopes = []

    while index < lines.length
      line = lines[index]

      if line.strip.empty? || line.strip.start_with?("#")
        index += 1
        next
      end

      indent = line[/\A */].length
      scopes.pop while scopes.any? && scopes.last[:indent] >= indent

      url_match = line.match(/\A(\s*url\s+)(["'])([^"']+)\2/)
      if url_match && url_match[3].start_with?(release_url_prefix)
        old_url = url_match[3]
        context = platform_context(scopes)
        arch_scope = scopes.reverse.find { |scope| ARCH_SCOPE_NAMES.include?(scope[:name]) }
        if context && arch_scope && conflicting_arch_dependency?(lines, arch_scope, context[1])
          context = nil
        end
        asset = asset_for_url(assets, old_url, target_version, context)

        lines[index] = replace_url_line(line, asset.fetch("browser_download_url"))
        url_count += 1

        next_index = index + 1
        next_index += 1 while next_index < lines.length && lines[next_index].strip.empty?
        unless next_index < lines.length
          raise UpdateError, "No sha256 line found after URL #{old_url}"
        end

        sha_line = lines[next_index]
        unless sha_line.match?(/\A(\s*sha256\s+)(["'])[0-9a-fA-F]{64}\2/)
          raise UpdateError, "Expected a sha256 line after URL #{old_url}, got: #{sha_line.strip}"
        end

        lines[next_index] = replace_sha_line(sha_line, sha256_for(asset))
        sha_count += 1
        index = next_index
      end

      scope_name = block_scope_name(line)
      if scope_name
        scopes << { indent: indent, name: scope_name, start: index }
      end

      index += 1
    end

    if url_count.zero?
      raise UpdateError, "No release URLs found for #{@repo} in #{formula_path}"
    end

    [lines.join, url_count, sha_count]
  end

  def replace_url_line(line, new_url)
    line.sub(/\A(\s*url\s+)(["'])[^"']+\2/) do
      "#{Regexp.last_match(1)}#{Regexp.last_match(2)}#{new_url}#{Regexp.last_match(2)}"
    end
  end

  def replace_sha_line(line, digest)
    line.sub(/\A(\s*sha256\s+)(["'])[0-9a-fA-F]{64}\2/) do
      "#{Regexp.last_match(1)}#{Regexp.last_match(2)}#{digest}#{Regexp.last_match(2)}"
    end
  end

  def replace_version_stanza(content, version)
    content.sub(/^(  version\s+)(["'])[^"']+\2/) do
      "#{Regexp.last_match(1)}#{Regexp.last_match(2)}#{version}#{Regexp.last_match(2)}"
    end
  end

  def sha256_for(asset)
    cache_key = asset["id"] || asset["browser_download_url"]
    return @digest_cache[cache_key] if @digest_cache.key?(cache_key)

    digest = asset["digest"].to_s[/\Asha256:([0-9a-f]{64})\z/i, 1]
    digest ||= download_sha256(asset.fetch("browser_download_url"))
    @digest_cache[cache_key] = digest.downcase
  end

  def download_sha256(url, redirects = 5)
    raise UpdateError, "Too many redirects while downloading #{url}" if redirects.negative?

    uri = URI.parse(url)
    unless uri.is_a?(URI::HTTP) || uri.is_a?(URI::HTTPS)
      raise UpdateError, "Unsupported asset URL: #{url}"
    end

    request = Net::HTTP::Get.new(uri)
    request["User-Agent"] = "qpromax-tap-formula-updater"
    if token && !token.empty? && github_host?(uri)
      request["Authorization"] = "Bearer #{token}"
    end

    response = Net::HTTP.start(
      uri.host,
      uri.port,
      use_ssl: uri.scheme == "https",
      open_timeout: 30,
      read_timeout: 300,
    ) { |http| http.request(request) }

    case response
    when Net::HTTPSuccess
      Digest::SHA256.hexdigest(response.body.to_s)
    when Net::HTTPRedirection
      location = response["location"]
      raise UpdateError, "Redirect for #{url} has no Location header" if location.nil?

      download_sha256(URI.join(uri.to_s, location).to_s, redirects - 1)
    else
      raise UpdateError, "Failed to download asset #{url}: HTTP #{response.code}"
    end
  end
end

if $PROGRAM_NAME == __FILE__
  formula_dir = DEFAULT_FORMULA_DIR
  versions_dir = DEFAULT_VERSIONS_DIR
  formula_paths = []
  requested_version = nil
  latest = false

  begin
    OptionParser.new do |options|
      options.banner = "Usage: #{File.basename($PROGRAM_NAME)} [options]"
      options.on("--formula PATH", "Formula file to update; may be repeated") do |value|
        formula_paths << value
      end
      options.on("--formula-dir DIR", "Directory to scan for formulas (default: #{DEFAULT_FORMULA_DIR})") do |value|
        formula_dir = value
      end
      options.on("--versions-dir DIR", "Directory with per-formula version files " \
                                      "(default: #{DEFAULT_VERSIONS_DIR})") do |value|
        versions_dir = value
      end
      options.on("--version VERSION", "Version to sync, e.g. 0.1.6 or v0.1.6") do |value|
        requested_version = value
      end
      options.on("--latest", "Use the latest GitHub release") { latest = true }
    end.parse!

    if latest && requested_version && !requested_version.strip.empty?
      raise UpdateError, "Use either --version or --latest, not both"
    end

    formula_paths = Dir.glob(File.join(formula_dir, "*.rb")).sort if formula_paths.empty?
    raise UpdateError, "No formula files found in #{formula_dir}" if formula_paths.empty?

    results = []
    failures = []

    formula_paths.each do |formula_path|
      begin
        updater = FormulaUpdater.new(
          formula_path: formula_path,
          versions_dir: versions_dir,
          token: ENV["GITHUB_TOKEN"],
        )
        results << updater.run(requested_version: requested_version, latest: latest)
      rescue StandardError => e
        name = File.basename(formula_path, ".rb")
        failures << "#{name}: #{e.class}: #{e.message}"
        results << Result.new(name, :failed, nil, false, 0, 0)
      end
    end

    changed = results.select(&:changed)
    changed_names = changed.map(&:name)
    changed_versions = changed.map { |result| "#{result.name}=#{result.version}" }
    failed_names = results.select { |result| result.status == :failed }.map(&:name)

    Dir.glob(File.join(versions_dir, "*")).each do |version_file|
      formula_name = File.basename(version_file)
      next if formula_paths.any? { |path| File.basename(path, ".rb") == formula_name }

      skipped_name = formula_name
      puts "#{skipped_name}: skipped (formula file not selected)"
    end

    puts "Changed formulas: #{changed_names.empty? ? 'none' : changed_names.join(', ')}"
    puts "Changed versions: #{changed_versions.empty? ? 'none' : changed_versions.join(', ')}"

    output_path = ENV["GITHUB_OUTPUT"]
    unless output_path.nil? || output_path.empty?
      File.open(output_path, "a") do |file|
        file.puts "changed=#{!changed.empty?}"
        file.puts "formulas=#{changed_names.join(',')}"
        file.puts "versions=#{changed_versions.join(',')}"
        file.puts "failed=#{!failures.empty?}"
        file.puts "failed_formulas=#{failed_names.join(',')}"
      end
    end

    unless failures.empty?
      failures.each { |message| warn "::error::#{message}" }
      exit 1
    end
  rescue OptionParser::ParseError, UpdateError => e
    warn "::error::#{e.message}"
    exit 1
  end
end
