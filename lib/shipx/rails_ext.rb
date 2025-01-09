class ActiveRecord::Base
  def log_time_taken
    start_time = Time.current
    yield
    end_time = Time.current()
    logger.info("#{caller_method_name} : " + (end_time - start_time).to_s)
  end

  def self.shipx_transaction(&block) 
    begin 
      self.transaction(&block)
      true
    rescue Exception => exception
      logger.error("ERROR >>>>>> #{exception.inspect}")
      backtrace = exception.backtrace.join("\n")
      logger.error("ERROR >>>>>> #{backtrace}")

      status = case 
        when exception.is_a?(ActiveRecord::RecordNotFound) then 404
        when exception.is_a?(ActiveRecord::RecordInvalid) then 412
        else 500
      end
      if Rails.application.config.shipx_notify_exception && status == 500
        #ExceptionNotification::Notifier.background_exception_notification(exception).deliver if status == 500
        #ExceptionNotifier::Notifier.delay.exception_notification(Rails.env, exception) if status == 500
        ExceptionNotifier.notify_exception(exception, env: Rails.env) if status == 500 
      end
      false 
    end
  end

  def self.shipx_destroy_all
    unless Rails.application.config.shipx_production
      xapian_callback     = self._destroy_callbacks.detect{|cb| cb.filter.eql?(:xapian_mark_needs_destroy)}
      audit_callback      = self._destroy_callbacks.detect{|cb| cb.filter.eql?(:audit_destroy)}

      self.skip_callback(:destroy, :before, :audit_destroy) if audit_callback
      self.skip_callback(:destroy, :after, :xapian_mark_needs_destroy) if xapian_callback
      
      self.destroy_all

      self.set_callback(:destroy, :before, :audit_destroy) if audit_callback
      self.set_callback(:destroy, :after, :xapian_mark_needs_destroy) if xapian_callback
    else
      self.destroy_all
    end
  end

  def self.remove_xapian_and_audit_callbacks
    self._destroy_callbacks.reject! { |cb| cb.filter.eql?(:xapian_mark_needs_destroy) || cb.filter.eql?(:audit_destroy) }
  end

  def val?
    valid? || errors.full_messages
  end

  def refresh 
    self.class.find_by_id(self.id) 
  end
end

# hack for simple captcha. Can be removed after Rails 3.2 (asset pipeline)
module Sprockets
  module Helpers
    module RailsHelper
    end
    module IsolatedHelper
    end
  end
end

module ActiveModel::AttributeMethods
  alias :old_method_missing :method_missing

  def method_missing(method, *args, &block)
    if method.to_s.end_with?("_previously_changed?") && respond_to?("#{method.to_s.chomp("_previously_changed?")}_changed?")
      send("#{method.to_s.chomp("_previously_changed?")}_changed?".to_sym)
    else
      old_method_missing(method, *args, &block)
    end
  end
end

module ActiveModel::Dirty
  def attribute_previously_changed?(attr)
    attribute_changed?(attr)
  end
end

module Barby
  class Code128
     def data=(data)
      a = "\xc5".force_encoding("ASCII-8BIT")
      b = "\xc6".force_encoding("ASCII-8BIT")
      c = "\xc7".force_encoding("ASCII-8BIT")
      data, *extra = data.split(/([#{a+b+c}])/n)
      @data = data || ''
      self.extra = extra.join unless extra.empty?
    end
  end
end

module ActiveRecord::Querying
  def method_missing(method, *args, &block)
    if method.to_s.include?("find_all_by")
      attr_string = method.to_s.split("find_all_by_").reject(&:blank?)[0]
      attrs = attr_string.split("_and_")

      raise "Invalid Argument List. Passed arttibutes are #{attrs.count} but passed values are #{args.count}" if attrs.count != args.count

      query = []
      attrs.each_with_index do |attr_val, index|
        query << "#{attr_val} = '#{args[index]}'"
      end
      final_query = query.join(" AND ")
      where(final_query)

    else
      old_method_missing(method, *args, &block)
    end
  end
end