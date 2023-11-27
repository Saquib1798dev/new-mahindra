class ShipxCache

  def self.trusted_cache_store?
    Rails.application.config.trusted_cache_stores.include?(Rails.cache.class.class_name)
  end

end

class ActiveRecord::Base

  def self.log_cache_time(method_name, key=nil, *attrs)
    start_time = Time.current.to_f if logger.debug?
    key = cache_key(method_name, key, *attrs)
    rtrn = yield(key, *attrs)
    end_time = Time.current.to_f if logger.debug?
    logger.debug "#{__called_from__.upcase}_TIME:  #{key} time: #{((end_time-start_time)*1000000).round} µs" if logger.debug?
    rtrn
  end

  def self.cache_fetch(expires_in = 6.hours, key=nil, *attrs)
    raise ArgumentError, "No Block Given" unless block_given?
    rtrn = log_cache_time(__called_from__, key, *attrs) do |key, *attrs|
      Rails.cache.fetch(key, expires_in: expires_in) do 
        logger.info "CACHE_COMPUTE_KEY: #{key}, expires_in: #{expires_in}, attributes: #{attrs}"
        yield(*attrs)
      end
    end
    rtrn
  end

  def self.cache_write(expires_in=6.hours, method_name=nil, key=nil, value=nil, *attrs)
    rtrn = log_cache_time(method_name, key, *attrs) do |key, *attrs|
      Rails.cache.write(key, value, expires_in: expires_in)
    end
    rtrn
  end

  def self.cache_read(method_name, key=nil, *attrs)
    rtrn = log_cache_time(method_name, key, *attrs) do |key, *attrs|
      Rails.cache.read(key)
    end
    rtrn
  end

  def self.cache_delete(method_name, key=nil, *attrs)
    log_cache_time(method_name, key, *attrs) do |key, *attrs|
      Rails.cache.delete(key)
    end
  end

  def self.cache_key(method_name, key=nil,  *attrs)
    if !key.present? && attrs.present? && attrs.size == 1
      attr = attrs.first
      key = attr if attr.is_a?(String)
      key = "#{attr.class&.name}-#{attr.id}" if !key.present? && attr.present? && attr.respond_to?(:class) && attr.respond_to?(:id) && attr.id.present?
    end
    key = attrs.present? ? Digest::MD5.hexdigest(attrs.to_s) : "" unless key.present?
    "/#{self}/#{method_name}/#{key}"
  end

end
