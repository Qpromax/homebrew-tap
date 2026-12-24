class Xmap < Formula
  desc "xmap, a fast port scanner"
  homepage "https://github.com/Qpromax/xmap"
  head "https://github.com/Qpromax/xmap.git", branch: "main"
  license "MIT"

  depends_on "rust" => :build

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    assert_predicate bin/"xmap", :executable?
  end
end
