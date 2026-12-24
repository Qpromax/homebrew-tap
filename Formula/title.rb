class Title < Formula
  desc "title.cpp — Pass through command output in real time while updating the terminal title bar"
  homepage "https://github.com/Qpromax/title"
  head "https://github.com/Qpromax/title.git", branch: "main"
  license "MIT"

  def install
    system ENV.cxx, "-std=c++17", "-O2", "-Wall", "-Wextra", "-o", "title", "main.cpp"
    bin.install "title"
  end

  test do
    assert_predicate bin/"title", :executable?
  end
end
