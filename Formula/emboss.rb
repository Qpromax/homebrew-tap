class Emboss < Formula
  desc "Run native apps inside kitty-protocol terminal panes"
  homepage "https://github.com/Qpromax/emboss"
  license "MIT"
  head "https://github.com/Qpromax/emboss.git", branch: "main"

  on_macos do
    on_arm do
      url "https://github.com/Qpromax/emboss/releases/download/v0.1.5/emboss-v0.1.5-macos-arm64.tar.gz"
      sha256 "563f41321490bdae9c29c73d0ba6f4aa6357c2420d9a5fa2290053f14758c679"
    end

    on_intel do
      url "https://github.com/Qpromax/emboss/releases/download/v0.1.5/emboss-v0.1.5-macos-arm64.tar.gz"
      sha256 "563f41321490bdae9c29c73d0ba6f4aa6357c2420d9a5fa2290053f14758c679"
      depends_on arch: :arm64
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/Qpromax/emboss/releases/download/v0.1.5/emboss-v0.1.5-linux-x86_64.tar.gz"
      sha256 "7d46b5eafe540f45a231792e81f51f6c451a8b2e528907361568c059d56f9bd0"
    end

    on_arm do
      url "https://github.com/Qpromax/emboss/releases/download/v0.1.5/emboss-v0.1.5-linux-x86_64.tar.gz"
      sha256 "7d46b5eafe540f45a231792e81f51f6c451a8b2e528907361568c059d56f9bd0"
      depends_on arch: :x86_64
    end
  end

  def install
    bin.install "emboss"
  end

  test do
    system bin/"emboss", "--help"
  end
end
