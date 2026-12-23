# frozen_string_literal: true

require 'test_helper'

describe RuboCop::Cop::Bottrall::NoComments do
  include CopHelper

  def cop_class = RuboCop::Cop::Bottrall::NoComments

  {
    'a trailing rbs-inline type' => "NAME = 'x' #: String\n",
    'an rbs-inline method type' => "#: (String) -> void\ndef run(value) = value\n",
    'the indented lines of an rbs-inline method type' => "#: (\n#    String\n#  ) -> void\ndef run(value) = value\n",
    'an rbs-inline type application' => "list = build #[String]\n",
    'an rbs-inline continuation line' => "#: (\n#|   Integer\n#| ) -> void\ndef run(value) = value\n",
    'an @rbs tag' => "# @rbs value: String\n# @rbs return: void\ndef run(value) = value\n",
    'a line continuing an @rbs tag' => "# @rbs value: String\n#   | Integer\ndef run(value) = value\n",
    'every line of an @rbs! block' => "# @rbs!\n#   type name = String\n#\n#   type age = Integer\n",
    'a Steep @dynamic annotation' => "# @dynamic name\nattr_reader :name\n",
    'a Steep @type annotation' => "# @type var name: String\nname = build\n",
    'a Steep @implements annotation' => "# @implements Comparable\n",
    'a shebang' => "#!/usr/bin/env ruby\n",
    'an SPDX license notice' => "# SPDX-License-Identifier: MIT\n",
    'a copyright notice' => "# Copyright (c) 2026 Jake Bottrall\n",
    'a release-please version block' => "# x-release-please-start-version\nVERSION = '1.0.0'\n# x-release-please-end\n",
    'a release-please marker on the version line' => "VERSION = '1.0.0' # x-release-please-version\n",
    'a release-please major marker' => "MAJOR = 1 # x-release-please-major\n",
    'a frozen_string_literal magic comment' => "# frozen_string_literal: true\n",
    'an encoding magic comment' => "# encoding: utf-8\n",
    'an rbs_inline magic comment' => "# rbs_inline: enabled\n",
    'a comment linking a URL' => "# The API rejects an empty list: https://github.com/example/api/issues/1\nrun\n",
    'a trailing comment linking a URL' => "run # http://example.com/issues/1\n",
    'every line of a comment that links a URL on one of them' =>
      "# The API rejects an empty list:\n# https://github.com/example/api/issues/1\n# Skip the call.\nrun\n",
    'a =begin block linking a URL' => "=begin\nhttps://github.com/example/api/issues/1\n=end\nrun\n"
  }.each do |exemption, source|
    it "leaves #{exemption} alone" do
      assert_empty offenses(source)
    end
  end

  it 'flags a prose comment' do
    assert_equal [1], offense_lines("# The API rejects an empty list.\nrun\n")
  end

  it 'flags a comment trailing code' do
    assert_equal [1], offense_lines("run # the slow path\n")
  end

  it 'flags a comment in a test file' do
    assert_equal [1], offense_lines("# Builds the fixture.\nrun\n", path: 'test/example_test.rb')
  end

  it 'flags each line of a comment, blank and indented ones included' do
    assert_equal [1, 2, 3], offense_lines("# Steps:\n#\n#   first the header\n")
  end

  it 'flags an indented comment that code separates from an annotation' do
    assert_equal [3], offense_lines("# @rbs value: String\nrun(value)\n#   indented\n")
  end

  it 'flags a prose comment directly below an annotation' do
    assert_equal [2], offense_lines("# @rbs value: String\n# Validates it.\ndef run(value) = value\n")
  end

  it 'flags an @-tag no tool reads' do
    assert_equal [1], offense_lines("# @param value [String]\ndef run(value) = value\n")
  end

  it 'flags a comment that a blank line separates from a linked one' do
    assert_equal [1], offense_lines("# Skip it.\n\n# https://example.com/issues/1\nrun\n")
  end

  it 'flags a comment below a trailing linked one' do
    assert_equal [2], offense_lines("run # https://example.com/issues/1\n# Skip it.\nrun\n")
  end

  it 'flags a trailing comment below a linked one' do
    assert_equal [2], offense_lines("# https://example.com/issues/1\nrun # the slow path\n")
  end

  it 'flags only the suppression below a linked comment' do
    assert_equal [2], offense_lines("# https://example.com/issues/1\n# rubocop:disable Style/Foo\nrun\n")
  end

  it 'flags a URL with no host' do
    assert_equal [1], offense_lines("# See https://\nrun\n")
  end

  {
    'a rubocop:disable directive' => "run # rubocop:disable Style/Foo -- the API demands it\n",
    'a rubocop:todo directive' => "run # rubocop:todo Style/Foo\n",
    'a rubocop:enable directive' => "# rubocop:enable Style/Foo\n",
    'a steep:ignore directive' => "run # steep:ignore\n",
    'a simplecov:disable directive' => "# simplecov:disable branch\n",
    'a :nocov: marker' => "# :nocov:\n",
    'a :nocov: marker written like an rbs-inline annotation' => "#:nocov:\n"
  }.each do |suppression, source|
    it "flags #{suppression}" do
      assert_equal [1], offense_lines(source)
    end

    it "flags #{suppression} that links a URL" do
      assert_equal [1], offense_lines("#{source.chomp} https://example.com/issues/1\n")
    end
  end

  it 'flags a rubocop:disable directive after a linked URL' do
    assert_equal [1], offense_lines("run # https://example.com/issues/1 # rubocop:disable Style/Foo\n")
  end

  it 'flags prose after a release-please marker' do
    assert_equal [1], offense_lines("VERSION = '1.0.0' # x-release-please-version, bumped on release\n")
  end

  it 'flags a =begin block' do
    assert_equal [1], offense_lines("=begin\nThe API rejects an empty list.\n=end\nrun\n")
  end

  it 'says what to do instead' do
    assert_equal ["Delete the comment and make the code obvious: rename what's unclear, or redesign what needs " \
                  'explaining. Pin a why in a test only as a last resort. The one exception is a workaround for an ' \
                  "actual issue in third-party code we don't control: say why it's needed and link the issue's URL. " \
                  'Never add a URL just to keep a comment.'],
                 offenses("# The API rejects an empty list.\n").map(&:message)
  end
end
