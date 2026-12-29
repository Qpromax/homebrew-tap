class Ftpxed < Formula
  desc "Lightweight FTP client TUI that fixes GBK/GB18030 filename garbling client-side"
  homepage "https://github.com/Qpromax/ftpxed"
  license "MIT"
  head "https://github.com/Qpromax/ftpxed.git", branch: "main"

  depends_on "libiconv"
  depends_on "ncurses"

  def install
    system "make", "install", "PREFIX=#{prefix}"
  end

  test do
    assert_equal "ftpxed 0.1.0", shell_output("#{bin}/ftpxed --version").chomp
  end
end
