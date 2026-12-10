# frozen_string_literal: true

#   Copyright 2026 CVS Health and/or one of its affiliates
#
#   Licensed under the Apache License, Version 2.0 (the "License");
#   you may not use this file except in compliance with the License.
#   You may obtain a copy of the License at
#
#       http://www.apache.org/licenses/LICENSE-2.0
#
#   Unless required by applicable law or agreed to in writing, software
#   distributed under the License is distributed on an "AS IS" BASIS,
#   WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
#   See the License for the specific language governing permissions and
#   limitations under the License.

class A11yCheck < Formula
  desc "Static analysis for SwiftUI accessibility issues, mapped to WCAG 2.2"
  homepage "https://github.com/cvs-health/ios-swiftui-accessibility-techniques"
  # Tags are bare semver (0.8.1), annotated. `revision:` must be the commit the tag points at:
  # `git rev-parse '0.8.1^{commit}'`, not `git rev-parse 0.8.1`, which returns the tag object.
  url "https://github.com/cvs-health/ios-swiftui-accessibility-techniques.git",
      tag:      "0.8.1",
      revision: "3d706359f64bdefd28cdb05455b667a21c561016"
  license "Apache-2.0"
  head "https://github.com/cvs-health/ios-swiftui-accessibility-techniques.git", branch: "main"

  depends_on xcode: ["15.0", :build]
  depends_on :macos

  def install
    cd "a11y-check" do
      # Stamp the real commit into --version. Non-fatal: without .git the binary reports
      # "unreleased" and still works.
      # Refresh the index first: Homebrew copies the checkout, so every file has a new mtime
      # and the script's dirty check would stamp "-dirty". Tags up to 0.8.1 lack the refresh.
      if File.exist?(".git") || File.exist?("../.git")
        quiet_system "git", "update-index", "-q", "--refresh"
        system "./generate-build-info.sh"
      end

      # Swift 6.2 + swift-argument-parser need a toolchain SDK that provides
      # SendableMetatype. Homebrew often sets SDKROOT to an older SDK, which
      # causes "cannot find type 'SendableMetatype' in scope". Unset so the
      # active toolchain's SDK is used.
      ENV.delete("SDKROOT")
      system "swift", "build", "-c", "release", "--disable-sandbox"
      bin.install ".build/release/a11y-check"
    end
  end

  test do
    (testpath/"Test.swift").write <<~SWIFT
      import SwiftUI
      struct TestView: View {
          var body: some View {
              Image(systemName: "star")
          }
      }
    SWIFT
    output = shell_output("#{bin}/a11y-check #{testpath}/Test.swift --format json 2>&1", 1)
    assert_match "image-missing-label", output
  end
end
