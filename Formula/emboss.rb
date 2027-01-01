class Emboss < Formula
  desc "Run native apps inside kitty-protocol terminal panes"
  homepage "https://github.com/Qpromax/emboss"
  version "0.1.5"
  license "MIT"
  head "https://github.com/Qpromax/emboss.git", branch: "main"

  on_macos do
    on_arm do
      url "https://github.com/Qpromax/emboss/releases/download/v0.1.3/emboss-v0.1.3-macos-arm64.tar.gz"
      sha256 "82a751ca807252881581fc11bb0413b8cb4d9dcd735c365996207196f4422ead"
    end

    on_intel do
      url "https://github.com/Qpromax/emboss/releases/download/v0.1.3/emboss-v0.1.3-macos-arm64.tar.gz"
      sha256 "82a751ca807252881581fc11bb0413b8cb4d9dcd735c365996207196f4422ead"
      depends_on arch: :arm64
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/Qpromax/emboss/releases/download/v0.1.3/emboss-v0.1.3-linux-x86_64.tar.gz"
      sha256 "17e54e4467b6f3072592445439ee9aed689fa4e7abdf1ceba699935715b5b8f0"
    end

    on_arm do
      url "https://github.com/Qpromax/emboss/releases/download/v0.1.3/emboss-v0.1.3-linux-x86_64.tar.gz"
      sha256 "17e54e4467b6f3072592445439ee9aed689fa4e7abdf1ceba699935715b5b8f0"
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
