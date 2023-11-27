module ShipX
  class Proxy
    def initialize(obj, attr_readers = nil, new_accessors = nil)
      @obj = obj
      @attr_readers = attr_readers || []
      @attr_readers.each do |sym|
        if Proxy.method_defined?(sym) && !is_vital(sym)
          Proxy.send :undef_method, sym
        end
      end
      new_accessors ||= []
      new_accessors.each do |attr|
        Proxy.send :attr_accessor, attr.to_sym
      end
    end
    def is_vital(sym)
      return sym.to_s =~ /method_missing/
    end

    def method_missing(symbol,*args)
      sym_present = @attr_readers.empty? || @attr_readers.select{ |sym| sym == symbol}.first
      if sym_present
        @obj.send(symbol,*args)
      end
    end
  end
end

