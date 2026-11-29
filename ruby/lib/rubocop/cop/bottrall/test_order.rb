# frozen_string_literal: true

class RuboCop::Cop::Bottrall::TestOrder < RuboCop::Cop::Base
  MSG = "describe '%<name>s' comes after '%<after>s', but %<source>s defines %<name>s first. Move it above '%<after>s'."

  def_node_matcher :described_name, '(block (send nil? :describe (str $_) ...) ...)'

  def_node_matcher :extends_self?, '(module _ (begin <(send nil? :extend (self)) ...>))'

  def on_new_investigation
    source = source_path(processed_source.file_path)
    return unless processed_source.ast && source && File.exist?(source)

    ranks = method_ranks(source)
    misplaced(method_describes(ranks), ranks).each do |node, name, after|
      add_offense(node.send_node, message: message(name, after, source))
    end
  end

  def external_dependency_checksum
    Digest::SHA1.hexdigest(
      sources_of_test_files.map do |path|
        "#{path}\0#{method_ranks(path).keys.join("\0")}"
      end.join("\0")
    )
  end

  private

  def source_path(test_path)
    match = %r{\A(?<root>.*/)?test/(?<path>.+)_test\.rb\z}.match(test_path)
    "#{match[:root]}lib/#{match[:path]}.rb" if match
  end

  def sources_of_test_files
    root = config.base_dir_for_path_parameters
    Dir.glob('**/test/**/*_test.rb', base: root)
       .map { |path| File.join(root, path) }
       .reject { |path| config.file_to_exclude?(path) }
       .map { |path| source_path(path) }
       .select { |path| File.exist?(path) }
  end

  def method_ranks(source)
    ast = RuboCop::ProcessedSource.from_file(
      source,
      config.target_ruby_version,
      parser_engine: config.parser_engine
    ).ast
    return {} unless ast

    ast.each_node(:def, :defs).map { |node| method_name(node) }.uniq.each_with_index.to_h
  end

  def method_name(node)
    scope = node.each_ancestor(:class, :module, :sclass).first
    singleton = node.defs_type? || scope&.sclass_type? || extends_self?(scope)
    "#{singleton ? '.' : '#'}#{node.method_name}"
  end

  def method_describes(ranks)
    processed_source.ast.each_node(:block)
                    .map { |node| [node, described_name(node)] }
                    .select { |_node, name| ranks.key?(name) }
  end

  def misplaced(describes, ranks)
    describes.filter_map.with_index do |(node, name), position|
      after = describes.first(position).map(&:last).find { |earlier| ranks[earlier] > ranks[name] }
      [node, name, after] if after
    end
  end

  def message(name, after, source)
    format(MSG, name:, after:, source: RuboCop::PathUtil.smart_path(source))
  end
end
