class ExtensionImpl
  def initialize(class_name, method_name)
    @klass  = TranstechHelper.get_class(class_name).presence
    Rails.logger.info("########## Unable to load extension class #{class_name}") if @klass.blank?
    @method_name = method_name
  end

  def invoke(object)
    @klass_instance = @klass.new if @klass.present?
    if @klass_instance.present? && @klass_instance.respond_to?(@method_name)
      @klass_instance.send(@method_name, object)
    else
      Rails.logger.info("########## Unable to load extension method #{@method_name} for class #{@klass.try(:name)}")
      nil
    end
  end

  protected 
    def uniq_check_attr
      "#{@klass.try(:name)}##{@method_name}"
    end
  
  private
    def hash
      uniq_check_attr.hash
    end
  
    def eql?(other)
      uniq_check_attr == other.uniq_check_attr
    end
  
    def ==(other)
      eql?(other)
    end
end

class ExtensionRegistry
  def initialize
    @map = Hash.new
  end

  def register(extension_point, role, company_id, class_name, method_name)
    _hash = hashify(extension_point, role, company_id)
    @map[_hash] = (extension_impls_for_hash(_hash) << ExtensionImpl.new(class_name, method_name)).uniq
  end

  def extension_impls_for(extension_point, role, company_id)
    extension_impls_for_hash(hashify(extension_point, role, company_id))
  end

  private 
    def hashify(*args)
      args.map(&:inspect).join('#').hash
    end

    def extension_impls_for_hash(_hash)
      @map[_hash] || []
    end
end

class ExtensionManager
  CONFIG_FILE='config/extensions.yml'
  class << self
    # participants is an array of {:role => '', :company_id => ''}
    def call_extension(extension_point, participants, obj)
      return nil unless extensions_implemented?(extension_point, participants)
      extension_impls_for(extension_point, participants).map { |impl| impl.invoke(obj) }
    end

    def extensions_implemented?(extension_point, participants)
      extension_impls_for(extension_point, participants).present?
    end

    def register(*args)
      registry.register(*args)
    end

    private 
      def registry
        @registry ||= ExtensionRegistry.new
      end

      def load_registry
        (YAML.load_file(CONFIG_FILE) || []).each do |hash|
          attributes_for_registry_and_register(hash)
        end
        a = Extension.find(:all, :select => 'id, extension_point, role, company_id, class_name, method_name').map(&:attributes).presence || []
        a.each do |hash|
          attributes_for_registry_and_register(hash)
        end
        registry
      end

      def extension_impls_for(extension_point, participants)
        return [] if participants.blank?
        participants.map { |p| registry.extension_impls_for(extension_point, p[:role], p[:company_id]) }.flatten.uniq.compact
      end

      def attributes_for_registry_and_register(hash)
        hash = hash.inject(Hash.new){ |temp, (k, v)| temp[k.downcase.to_sym] = v; temp }
        extension_point = hash[:extension_point].to_sym
        role = hash[:role].to_sym
        company_id = hash[:company_id].to_i
        class_name = hash[:class_name].to_s.classify
        method_name = hash[:method_name]
        register(extension_point, role, company_id, class_name, method_name)
      end
  end

  load_registry
end
