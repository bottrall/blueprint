# frozen_string_literal: true

require 'test_helper'

describe Upkeep::PatchReview do
  def change(path, old_mode: '100644', new_mode: '100644')
    Upkeep::RawDiff::Change.new(old_mode:, new_mode:, path:)
  end

  describe '.decide_mechanical' do
    let(:lockfile) { 'rbs_collection.lock.yaml' }

    def decide(*changes) = Upkeep::PatchReview.decide_mechanical(changes, repo: 'bottrall/example')

    it 'refuses a symlink' do
      assert_match(/\Arefuse .*regular file/, decide(change(lockfile, new_mode: '120000')))
    end

    it 'refuses another file beside the lockfile' do
      assert_match(/\Arefuse .*only change/, decide(change('app.rb'), change(lockfile)))
    end

    it 'refuses an executable lockfile' do
      assert_match(/\Arefuse .*executable/, decide(change(lockfile, new_mode: '100755')))
    end

    it 'pushes the lockfile' do
      assert_equal 'push', decide(change(lockfile))
    end
  end

  describe '.decide_agent' do
    def decide(*changes, repo: 'bottrall/example')
      Upkeep::PatchReview.decide_agent(changes, repo:, safe_paths: [/^Gemfile\.lock$/])
    end

    { 'a symlink' => '120000', 'a submodule' => '160000' }.each do |name, mode|
      it "refuses #{name}" do
        assert_match(/\Arefuse .*regular file/, decide(change('Gemfile.lock', old_mode: '000000', new_mode: mode)))
      end

      it "refuses to remove #{name}" do
        assert_match(/\Arefuse .*regular file/, decide(change('Gemfile.lock', old_mode: mode, new_mode: '000000')))
      end
    end

    it 'refuses an unusual file name' do
      assert_match(/\Arefuse .*unusual/, decide(change("app\n.rb")))
    end

    it 'refuses a file deleted from .github/ beside a safe one' do
      deletion = change('.github/workflows/ci.yml', new_mode: '000000')

      assert_equal 'refuse the patch touches .github/', decide(deletion, change('Gemfile.lock'))
    end

    %w[upkeep/scripts/lib.sh default.json].each do |path|
      it "refuses workshop's #{path}" do
        assert_match(/\Arefuse .*workshop/, decide(change(path), repo: 'bottrall/workshop'))
      end
    end

    it "asks for review of another repo's default.json" do
      assert_equal 'review', decide(change('default.json'))
    end

    it 'asks for review of a file outside the safe paths' do
      assert_equal 'review', decide(change('Gemfile.lock'), change('app.rb', new_mode: '000000'))
    end

    it 'asks for review of an executable file' do
      assert_equal 'review', decide(change('Gemfile.lock', new_mode: '100755'))
    end

    it 'pushes a safe file' do
      assert_equal 'push', decide(change('Gemfile.lock'))
    end
  end
end
