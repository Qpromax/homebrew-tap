class Title < Formula
  desc "Update the terminal title bar with the output of real-time commands"
  homepage "https://github.com/Qpromax/title"
  version "0.1.5"
  license "MIT"
  head "https://github.com/Qpromax/title.git", branch: "main"

  on_macos do
    on_arm do
      url "https://github.com/Qpromax/title/releases/download/v0.1.5/title-v0.1.5-darwin-arm64.tar.gz"
      sha256 "11f9656b1d3990dac57ba7376947229d7d03096f36c8efbd6c6fe8d142d69ad7"
    end

    on_intel do
      url "https://github.com/Qpromax/title/releases/download/v0.1.5/title-v0.1.5-darwin-arm64.tar.gz"
      sha256 "11f9656b1d3990dac57ba7376947229d7d03096f36c8efbd6c6fe8d142d69ad7"
      depends_on arch: :arm64
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/Qpromax/title/releases/download/v0.1.5/title-v0.1.5-linux-amd64.tar.gz"
      sha256 "bdc0c9312b743871db7ba93321831d0a0ed535f421b1f3da48757cd684be5b23"
    end

    on_arm do
      url "https://github.com/Qpromax/title/releases/download/v0.1.5/title-v0.1.5-linux-amd64.tar.gz"
      sha256 "bdc0c9312b743871db7ba93321831d0a0ed535f421b1f3da48757cd684be5b23"
      depends_on arch: :x86_64
    end
  end

  def install
    bin.install "title"
  end

  test do
    assert_predicate bin/"title", :executable?
  end
end
