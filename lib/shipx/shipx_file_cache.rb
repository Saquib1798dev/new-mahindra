# TODO Use Rails cache, but for time being.
module ShipxFileCache
  class << self
    def through_cache(key, attributes, minimum_limit=2000)
      return cached_data(key) if file_cache_exists?(key)
      data = yield
      cache_and_return(key, attributes, minimum_limit, data)
    end


    # below all are private
    def default_file_cache_folder
      cache_dir = File.join(Rails.root, 'tmp', 'file_cache')
      FileUtils.mkdir_p(cache_dir) unless File.directory?(cache_dir)
      cache_dir
    end

    def file_cache_name(key)
      File.join default_file_cache_folder, key
    end

    def file_cache_exists?(key)
      File.exists?(file_cache_name(key))
    end

    def cached_data(key)
      YAML.load(File.read(file_cache_name(key)))
    end

    def cacheable_data(attributes, data)
      attrs = attributes.map { |attr| attr.to_sym if attr.respond_to?(:to_sym) }.compact
      data.map do |element|
        hash = Hash.new.tap do |h|
          attrs.map { |attr| h[attr] = element.send(attr) if element.respond_to?(attr) }
        end
        OpenStruct.new(hash)
      end
    end

    def cache_and_return(key, attributes, minimum_limit, data)
      cacheable_data(attributes, data).tap do |to_be_cached|
        if to_be_cached.size >= minimum_limit && !file_cache_exists?(key)
          File.open(file_cache_name(key), "w") { |f| f.write(YAML.dump(to_be_cached)) }
        end
      end
    end

    def flush_all_cache
    end

    def flush_cache(key)
    end
  end
end
