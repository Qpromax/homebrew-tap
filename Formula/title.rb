class Title < Formula
  desc "Update the terminal title bar with the output of real-time commands"
  homepage "https://github.com/Qpromax/title"
  version "0.1.3"
  license "MIT"
  head "https://github.com/Qpromax/title.git", branch: "main"

  on_macos do
    on_arm do
      url "https://github.com/Qpromax/title/releases/download/v0.1.0/title-v0.1.0-macos-arm64.tar.gz"
      sha256 "16a25ecddea753b04f39eb901208295fb4e2995059b96a2621ce9c94980f6bdc"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/Qpromax/title/releases/download/v0.1.0/title-v0.1.0-linux-x86_64.tar.gz"
      sha256 "0ce80577b9a64b9a7e38474072ab321e026baa6290f5df7d4e302a92663e0cf9"
    end
  end

  def install
    bin.install "title"
  end

  test do
    assert_predicate bin/"title", :executable?
  end
end
