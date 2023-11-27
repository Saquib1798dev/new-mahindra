class String
  def sanitize!
    unless self.blank?
      self.strip!
      self.gsub!( /\A"/m, "" )
      self.gsub!( /"\Z/m, "" )
      self.strip! # for such strings: %{""}
      self
    end
  end

  def sanitize_for_xml_json_key!
    self.sanitize!
    self.gsub!(/["'\?\.&$#<>\\\r\n\b\f,]/, '')
    self.gsub!(/[\s\t]/,'_')
    self.gsub!(/\_+/,'_')
    self.downcase!
  end

  def downcase_and_remove_spaces
    self.gsub(/\s/, '').downcase
  end

  def underscorize
    self.gsub(/\s/, '_').gsub(/,/, '')
  end

  def wrap(col = 80)
    self.gsub(/(.{1,#{col}})( +|$\n?)|(.{1,#{col}})/, "\\1\\3\n") 
  end

  def my_pluralize(count)
    if count.to_i > 1
      self.pluralize
    else
      self
    end
  end

  def xapianize
    self.split(" ").map { |x| x + "*" }.join(" ")
  end

  def is_numeric?
    true if Float(self) rescue false
  end

  def is_date?
    true if Date.parse(self) rescue false
  end 

  def is_integer?
    true if Integer(self, 10) rescue false
  end

  def likefy
    return "%#{self.strip.gsub(/\s+/, '%')}%"
  end

end

class Float
  def precision
    first, *rest = self.to_s.split(".")
    rest.first ? rest.first.size : 0
  end
end

class Array
  def not_empty?
    !self.empty?
  end

  def exclude?(value)
    !self.include?(value)
  end
  
  def selectify(text=nil)
    self.unshift ['Select ' + text.to_s, nil] if self.size != 1
    self
  end

  def select_dropdown(text=nil)
    self.unshift ['Select ' + text.to_s, nil] if self.size != 0
    self
  end

  def count_by(&block)
    _block = block_given? ? block : Proc.new{ |e| e }
    Hash.new.tap do |_h|
      self.group_by(&_block).map{ |k, v| _h[k] = v.size }
    end
  end

  def safe_join_for_html(separator=",")
    separator = separator.to_s.html_safe
    out = "".html_safe
    self.each_with_index do |element, index|
      out += separator unless index == 0
      out += element.to_s
    end
    out
  end

  def all
    self
  end
end

module Kernel
 private
 def caller_method_name
   caller[1] =~ /`([^']*)'/
   $1
 end

 def this_method_name
   caller[0] =~ /`([^']*)'/
   $1
 end
end

module HackedSendLater
  def send_later(method, *args)
    self.send_later_with_options({}, method, *args)
  end

  def send_later_at(time, method, *args)    
    if Rails.application.config.shipx_override_asynch
      self.send_later_with_options({}, method, *args)
    else
      self.send_later_with_options({run_at: time}, method, *args)
    end
  end

  def send_later_with_options(params, method, *args)
    params = {} unless params.is_a?(Hash)
    self.send(:delay, params).send(method.to_sym, *args)
  end
end
Object.send(:include, HackedSendLater)


module Enumerable
  def duplicates
    inject({}) {|h,v| h[v]=h[v].to_i+1; h}.reject{|k,v| v==1}.keys
  end

  def fields(*methds)
    map do |elem|
      methds.map { |methd| elem.respond_to?(methd) ? elem.send(methd) : nil }
    end
  end
end

class Object
  def presence
    self if present?
  end

  def pickifsingle
    return self unless self.respond_to?(:size) && self.respond_to?(:first)
    self.size == 1 ?  self.first : self
  end

  # added for Rails3. This is removed from rails 3. Needed for xapian
  def extended_by
    ancestors = class << self; ancestors end
    ancestors.select { |mod| mod.class == Module } - [ Object, Kernel ]
  end
end

class Hash
  def remove!(*keys)
    keys.each{|key| self.delete(key) }
    self
  end

  #non-destructive version
  def remove(*keys)
    self.dup.remove!(*keys)
  end
end

#fix for gsub
#https://makandracards.com/makandra/11171-how-to-fix-gsub-on-safebuffer-objects
class ActiveSupport::SafeBuffer
  def gsub(*, &block)
    if block_given?
      super do |*other_args|
        Thread.current[:LAST_MATCH_DATA] = $~
        eval("$~ = Thread.current[:LAST_MATCH_DATA]", block.binding)
        block.call(*other_args)
      end
    else
      super.to_str
    end
  end
end
