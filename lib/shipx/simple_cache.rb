# TODO Use Rails cache, but for time being.
module SimpleCache
  def all
    #@all_cache ||= super.map(&:freeze) # freeze so you don't modify the cached objects
    @all_cache ||= super # freeze so you don't modify the cached objects
  end

  def find_by_name(name)
    all.detect { |t| t.name.to_s.downcase == name.to_s.downcase }
  end

  def find_by_id(id)
    all.detect { |t| t.id == id }
  end

  def flush_all_cache
    @all_cache = nil
  end

  def all_ids
    @all_ids ||= all.collect { |t| t.id }
  end
end
