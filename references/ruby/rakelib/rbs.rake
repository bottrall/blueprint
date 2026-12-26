# frozen_string_literal: true

def signature_files(pattern)
  Dir[pattern].to_h { |path| [path, File.read(path)] }
end

namespace :rbs do
  desc 'Fail if rbs_collection.lock.yaml is out of date with rbs_collection.yaml or Gemfile.lock'
  task :collection_check do
    before = File.read('rbs_collection.lock.yaml')
    sh 'rbs collection update', verbose: false
    next if File.read('rbs_collection.lock.yaml') == before

    File.write('rbs_collection.lock.yaml', before)
    abort 'rbs_collection.lock.yaml is out of date; run `bundle exec rbs collection update` and commit the result'
  end

  desc 'Fail if a class sig/ declares `< Data` is declared again anywhere in sig/'
  task :lint_data do
    require_relative 'sig_check'

    offences = SigCheck.reopened_data_classes(signature_files('sig/**/*.rbs'))
    abort offences.join("\n") unless offences.empty?
  end

  desc 'Fail if sig/generated has a parameter `untyped` although its # @rbs tag gives it a type'
  task :lint_tags do
    require_relative 'sig_check'

    offences = SigCheck.untyped_tagged_parameters(signature_files('sig/generated/**/*.rbs'))
    abort offences.join("\n") unless offences.empty?
  end
end
