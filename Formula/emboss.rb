class Emboss < Formula
  desc "Run native apps inside kitty-protocol terminal panes"
  homepage "https://github.com/Qpromax/emboss"
  license "MIT"
  head "https://github.com/Qpromax/emboss.git", branch: "main"

  on_macos do
    on_arm do
      url "https://github.com/Qpromax/emboss/releases/download/v0.1.6/emboss-v0.1.6-macos-arm64.tar.gz"
      sha256 "5576db9a9dc51a73d1eca2fffedad349d2263db5b9b645543b8f6e6ee7ee748c"
    end

    on_intel do
      url "https://github.com/Qpromax/emboss/releases/download/v0.1.6/emboss-v0.1.6-macos-arm64.tar.gz"
      sha256 "5576db9a9dc51a73d1eca2fffedad349d2263db5b9b645543b8f6e6ee7ee748c"
      depends_on arch: :arm64
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/Qpromax/emboss/releases/download/v0.1.6/emboss-v0.1.6-linux-x86_64.tar.gz"
      sha256 "aef95131c2776d832b9cf2b99380bfe7e97725f0e8bae491b0ef64ac591df126"
    end

    on_arm do
      url "https://github.com/Qpromax/emboss/releases/download/v0.1.6/emboss-v0.1.6-linux-x86_64.tar.gz"
      sha256 "aef95131c2776d832b9cf2b99380bfe7e97725f0e8bae491b0ef64ac591df126"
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
