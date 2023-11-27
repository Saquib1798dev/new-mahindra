module AdditionalRefConcern
  extend ActiveSupport::Concern

  OPERATORS = {equals: :==, not_equals: :!=}

  included do 
    has_one    :additional_ref, as: :additional_referenceable, dependent: :destroy, inverse_of: :additional_referenceable
    accepts_nested_attributes_for :additional_ref, allow_destroy: true

    def self.configure_additional_ref(_company_method_array, _entity_name=nil, options={})
      raise "configure_additional_ref must have array of company_methods as parameter" unless _company_method_array.present?
      self.const_set("ADDITIONAL_REF_COMPANY_METHODS", _company_method_array)
      self.const_set("ADDITIONAL_REF_ENTITY_NAME", _entity_name.to_s.presence || self.class.base_class.name)
      self.const_set("ADDITIONAL_REF_VIEW_PRIVILEGES", [options[:view_privileges]].flatten.compact)
      self.const_set("ADDITIONAL_REF_MANAGE_PRIVILEGES", [options[:manage_privileges]].flatten.compact)
    end
  end

  def can_user_manage_additional_ref?(user)
    user_has_privilege?(user, "manage")
  end

  def can_user_view_additional_ref?(user)
    user_has_privilege?(user, "view")
  end

  def user_has_privilege?(user, purpose) 
    return false unless user.present? &&  purpose.present?
    privilege_symbols = case purpose
                        when "manage"
                          self.class.const_get('ADDITIONAL_REF_MANAGE_PRIVILEGES')
                        when "view"
                          self.class.const_get('ADDITIONAL_REF_VIEW_PRIVILEGES')
                        else
                          []
                        end
    return true unless privilege_symbols.present?
    privilege_symbols.each do |privilege_symbol|
      return true if user.has_privilege?(privilege_symbol)
    end
    false
  end

  def build_additional_ref_for_company(company_id=nil)
    _build = build_additional_ref
    _build.data = Hash[additional_ref_configs_for_company_and_entity(company_id).map{|x| [x.name, nil]}]
    _build
  end

  def additional_ref_data
    additional_ref&.data.presence || {}
  end

  def additional_ref_json
    additional_ref_data.to_json
  end

  def additional_ref_with_config(company_id=nil)
    return @additional_ref_with_config if @additional_ref_with_config.present?
    _additional_ref_data = additional_ref&.data.presence || {}
    company_id = company_ids_for_additional_ref unless company_id.present?
    retrn = Hash[_additional_ref_data.map{|k,v| [k, {"value" => v } ] } ]
    @additional_ref_with_config = retrn.deep_merge!(additional_ref_config(company_id))
  end

  def additional_ref_config(company_id=nil)
    Hash[additional_ref_configs_for_company_and_entity(company_id).map{|x| [x.name.to_s, x.additional_attributes.merge({ui_group_name: x.ui_group_name})]}]
  end

  def additional_ref_configs_for_company_and_entity(company_id=nil)
    return  @additional_ref_configs_for_company_and_entity if  @additional_ref_configs_for_company_and_entity.present?
    company_id = company_ids_for_additional_ref unless company_id.present?
    @additional_ref_configs_for_company_and_entity =  AdditionalRefConfig.additional_ref_configs_for_company_and_entity(company_id, self.class.const_get('ADDITIONAL_REF_ENTITY_NAME')).to_a
    @additional_ref_configs_for_company_and_entity.to_a.delete_if do |c|
      next unless c.additional_attributes[:filters].present?
      # We check all filters and break and eventually delete addtiional_attribute if any filter doesn't satisy condition
      remove_additional_attribute = c.additional_attributes[:filters].each_with_object(false) do |filter, remove|
        remove = filter[:key].blank? || !self.respond_to?(filter[:key].to_sym) || !self.send(filter[:key]).to_s.send(OPERATORS[filter[:oper].to_sym], filter[:value])
        break true if remove
      end
      remove_additional_attribute
    end
    @additional_ref_configs_for_company_and_entity
  end

  def company_ids_for_additional_ref
    raise "Macro configure_additional_ref missing" unless  self.class.const_get('ADDITIONAL_REF_COMPANY_METHODS').present?
    return @company_ids_for_additional_ref if @company_ids_for_additional_ref.present?
    @company_ids_for_additional_ref = []
    self.class.const_get('ADDITIONAL_REF_COMPANY_METHODS').each do |m|
      @company_ids_for_additional_ref.push(self.send(m.to_sym)) if self.respond_to?(m.to_sym)
    end
    @company_ids_for_additional_ref.flatten.compact! || @company_ids_for_additional_ref.flatten
  end

end
