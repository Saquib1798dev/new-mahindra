# app/models/concerns/xmlable.rb
module Xmlable
  extend ActiveSupport::Concern
  EVENT_ATTRS = Event.column_names.map(&:to_sym)

  def to_xml(options = {}, &block)
    XmlSerializer.new(self, options).serialize(&block)
  end

  class XmlSerializer < ActiveModel::Serializers::Xml::Serializer #:nodoc:
  end

  # def to_xml(options)
  #   options[:indent] ||= 2
  #   xml = options[:builder] ||= Builder::XmlMarkup.new(:indent => options[:indent])
  #   xml.instruct! unless options[:skip_instruct]
  #   attrs = options[:methods].present? ? options[:methods] : EVENT_ATTRS
  #   xml.event do
  #     attrs.each do |attr|
  #       next unless respond_to?(attr)
  #       value = send(attr)
  #       value = value.send(:xmlschema) if value.respond_to?(:xmlschema)
  #       xml.tag!(attr.to_s.gsub("_", "-"), value) if respond_to?(attr)
  #     end
  #   end
  # end
end