class Title < Formula
  desc "Update the terminal title bar with the output of real-time commands"
  homepage "https://github.com/Qpromax/title"
  license "MIT"
  head "https://github.com/Qpromax/title.git", branch: "main"

  on_macos do
    on_arm do
      url "https://github.com/Qpromax/emboss/releases/download/v0.1.3/emboss-v0.1.3-macos-arm64.tar.gz"
      sha256 "sha256:16a25ecddea753b04f39eb901208295fb4e2995059b96a2621ce9c94980f6bdc"
    end

    on_intel do
      url "https://github.com/Qpromax/emboss/releases/download/v0.1.3/emboss-v0.1.3-macos-arm64.tar.gz"
      sha256 "sha256:16a25ecddea753b04f39eb901208295fb4e2995059b96a2621ce9c94980f6bdc"
      depends_on arch: :arm64
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/Qpromax/emboss/releases/download/v0.1.3/emboss-v0.1.3-linux-x86_64.tar.gz"
      sha256 "sha256:0ce80577b9a64b9a7e38474072ab321e026baa6290f5df7d4e302a92663e0cf9"
    end

    on_arm do
      url "https://github.com/Qpromax/emboss/releases/download/v0.1.3/emboss-v0.1.3-linux-x86_64.tar.gz"
      sha256 "sha256:0ce80577b9a64b9a7e38474072ab321e026baa6290f5df7d4e302a92663e0cf9"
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
