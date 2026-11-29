# frozen_string_literal: true

class RuboCop::Cop::Bottrall::TestOrder < RuboCop::Cop::Base
  MSG = "describe '%<name>s' comes after '%<after>s', but %<source>s defines %<name>s first. Move it above '%<after>s'."

  def on_new_investigation
    source = RuboCop::Cop::Bottrall::TestMapping.source_path(processed_source.file_path)
    return unless processed_source.ast && source && File.exist?(source)

    ranks = RuboCop::Cop::Bottrall::TestMapping.method_names(source, config).each_with_index.to_h
    misplaced(method_describes(ranks), ranks).each do |node, name, after|
      add_offense(node.send_node, message: message(name, after, source))
    end
  end

  def external_dependency_checksum
    RuboCop::Cop::Bottrall::TestMapping.method_names_checksum(config)
  end

  private

  def method_describes(ranks)
    RuboCop::Cop::Bottrall::TestMapping.describes(processed_source.ast).select { |_node, name| ranks.key?(name) }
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
