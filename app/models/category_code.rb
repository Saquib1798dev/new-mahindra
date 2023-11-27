class CategoryCode < ActiveRecord::Base
  include TagConcern
  configure_tag manage_privileges: :manage_company_tags
  has_many :ct_task_types, class_name: "Ct::TaskType"
  has_many :category_code_company_ref, dependent: :destroy
  belongs_to :company
  belongs_to :category_code_type, :foreign_key => :category, :primary_key => :category
  validates_presence_of :name, :category
  validates_uniqueness_of :name, :scope => [:category, :company_id, :reference_1, :reference_2]
  validate :special_check_for_naming
  validate :validate_presence_of_category_name_in_default
  validate :validate_presence_of_reference, :if => Proc.new { |c| c.category == 'RequestType' || c.category == 'DocumentType' || c.category == "Activity" }
  after_save :clear_charge_type_cache, if: Proc.new{ |c| c.category == 'ChargeType' }
  after_destroy :clear_charge_type_cache, if: Proc.new{|c| c.category == 'ChargeType'}
  after_save :clear_unit_type_cache, if: Proc.new { |c| c.category == CategoryCode::UNIT_TYPE }
  after_destroy :clear_unit_type_cache, if: Proc.new { |c| c.category == CategoryCode::UNIT_TYPE }

  COD_SYSTEM_PAYMENT_MODE_TYPES = ['Cash', 'Cheque', 'Card', 'DD']
  UNIT_TYPE = 'UnitType'
  TRIP_TYPE = 'Triptype'
  CONSIGNMENT_TYPE = 'ConsignmentType'
  TRIP_DELAY_REASON = 'TripDelayReason'
  REQUEST_TYPE = 'RequestType'
  CHARGE_TYPE  = 'ChargeType'
  PAYMENT_TERMS = "PaymentTerms"
  POSSIBLE_RECOVERY_OPTION = "PossibleRecoveryOption"
  PRINTER_CODE = "PrinterCode"
  REPORT_PERIODICITY = "ReportPeriodicity"
  TYPE_CATEGORY = 'Category'
  VALID_TYPES = [TYPE_CATEGORY]
  CONTRACT = 'Contract'
  E_INVOICE_CANCEL_REASONS = "EInvoiceCancelReasons"
  RECONCILE_REASON_CODE = "ReconcileReasonCode"
  CREDIT_OR_DEBIT_REASON_CODE = "CreditDebitNoteReasonCode"
  FUEL_LOCATION = "FuelLocation"
  LR_INVOICE_NUMBER_UNIQUENESS_BY = "LrInvoiceNumberUniquenessBy"
  COMPANY_TYPE = "CompanyType"
  LEGAL_ENTITY_TYPE = "LegalEntityType"
  TAGS = "Tags"
  RETURN_REASON = "ReturnReason"
  BOOLEAN_VALUES = "BooleanValues"
  PAYMENT_MODE_TYPE  = "PaymentModeType"
  LEDGER_TYPE = 'LedgerType'
  CUSTOM_DROP_DOWN   = "CustomDropDown"
  def validate_presence_of_reference
    if category_code_type.reference_1_type == CategoryCode::TYPE_CATEGORY
      cat_name = CategoryCode.where(category: category_code_type.reference_1_desc).map(&:name)
      errors.add(:base,"Invalid #{category_code_type.reference_1_desc}") unless cat_name.include?(reference_1)
    end
  end

  def company_tags(_company_id=nil)
    _company_id ||= self.company_id
    self.tags.where(shipx_customer_id: _company_id)
  end

  def update_tags(current_company, param_ids)
    param_ids = param_ids.presence || []
    shipx_customer_id = current_company.shipx_customer.try(:id)
    to_be_created = []
    to_be_deleted = []
    if param_ids.present?
      ci_tags = Tag.where(id: param_ids, shipx_customer_id: shipx_customer_id)
      ci_tags.each do |tg|
        if self.tag_relationships.where(tag_id: tg.try(:id)).blank?
          to_be_created << tg.try(:id)
        end
      end
    end
    if (self.tag_relationships.map(&:tag_id).map(&:to_s) - param_ids.map(&:to_s)).present?
      to_be_deleted = self.tag_relationships.map(&:tag_id).map(&:to_s) - param_ids.map(&:to_s)
    end
    flag              = true
    TagRelationship.transaction do
      to_be_created.each do |tag_id|
        flag = self.tag_relationships.create(tag_id: tag_id) && flag
      end
      to_be_deleted.each do |tag_id|
        tr = self.tag_relationships.find_by_tag_id(tag_id)
        if tr.present?
          flag = tr.destroy && flag
        end
      end
      self.save
    end
    flag && self.tags.map(&:tag).join(', ')
  end

  def self.code_objects_for_name(name, c=nil, company_id=nil)
    c.present? ? where(name: name, category: c, company_id: category_code_companies(company_id)).all : []
  end

  def self.code_objects_for(c=nil, company_id=nil)
    c.present? ? where(:category=> c, :company_id=> category_code_companies(company_id)).all : []
  end

  def self.code_names_for(c=nil, company_id=nil)
    c.present? ? where(:category=> c, :company_id=> category_code_companies(company_id)).pluck(:name).compact.uniq : []
  end

  def self.code_names_for_reference1(c=nil, company_id=nil, _reference_1=nil)
    c.present? ? where(:category=> c, :company_id=> category_code_companies(company_id), :reference_1=> _reference_1).pluck(:name).compact.uniq : []
  end

  def self.codes_for(c=nil, company_id=nil, without_ref=nil)
    cct = category_code_type(c)
    c.present? ? where(:category=> c, :company_id=> category_code_companies(company_id)).map{ |cat| without_ref ? cat.name : (cat.name +  cat.join_refs(cct)) } : []
  end

  def self.codes_and_ids_for(c=nil, company_id=nil)
    cct = category_code_type(c)
    c.present? ? where(:category => c, :company_id=> category_code_companies(company_id)).map{ |cat| [cat.id, cat.name + cat.join_refs(cct)] }.flatten.map(&:to_s) : []
  end

  def self.list_with_name(c=nil, select_option=true, company_id=nil)
    cct = category_code_type(c)
    list = c.present? ? where(:category => c, :company_id=> category_code_companies(company_id)).map { |c| [c.name + c.join_refs(cct), c.name] } : []
    list.unshift(['Select', nil]) if select_option
    list
  end

  def self.list_with_name_for_request(c=nil, select_option=true, company_id=nil, current_user)
    cct = category_code_type(c)
    ftl_service_list = current_user.provided_service_option_list(true, true) 
    unless ftl_service_list.blank?
    list = c.present? ? where(:category => c, :company_id=> category_code_companies(company_id)) : []
    else
    list = c.present? ? where(:category => c, :company_id=> category_code_companies(company_id),:reference_1=> "CONSIGNMENT") : []
    end
    list.map { |c| [c.name + c.join_refs(cct), c.name, {"data-ref" => c.reference_1 }] }
  end

  def self.list_with_name_for_shipper_request(c=nil, select_option=true, company_id=nil, current_user)
    cct = category_code_type(c)
    ftl_service_list = company_id.subscribed_service_option_list 
    unless ftl_service_list.blank?
    list = c.present? ? where(:category => c, :company_id=> category_code_companies(company_id)) : []
    else
    list = c.present? ? where(:category => c, :company_id=> category_code_companies(company_id),:reference_1=> "CONSIGNMENT") : []
    end
    list.map { |c| [c.name + c.join_refs(cct), c.name, {"data-ref" => c.reference_1}] }
  end

  def self.list_for(c=nil, select_option=true, company_id=nil, with_id=true, with_percentage = false)
    cct = category_code_type(c)
    if with_percentage
      list = c.present? ? where(:category => c, :company_id=> category_code_companies(company_id)).map { |c| [c.name + "%", c.id] } : []
    elsif with_id
      list = c.present? ? where(:category => c, :company_id=> category_code_companies(company_id)).map { |c| [c.name + c.join_refs(cct), c.id] } : []
    else
      list = c.present? ? where(:category => c, :company_id=> category_code_companies(company_id)).map { |c| [c.name + c.join_refs(cct), c.name + c.join_refs(cct)] } : [] 
    end
    list.unshift(['Select', nil]) if select_option
    list
  end

  def self.tds_percentage_list(select_option=true,company_id=nil, with_name = false, with_percentage=true)
    c = "TDSPercentage"
    cct = category_code_type(c)
    if with_name
      list = c.present? ? where(:category => c, :company_id=> category_code_companies(company_id)).map { |c| [with_percentage ? c.name + "%" + c.join_refs(cct) : c.name + c.join_refs(cct), c.name] } : []
    else
      list = c.present? ? where(:category => c, :company_id=> category_code_companies(company_id)).map { |c| [with_percentage ? c.name + "%" + c.join_refs(cct) : c.name + c.join_refs(cct) , c.id ] } : []
    end
    list.unshift(['Select', nil]) if select_option
    list
  end

  def self.category_code_type(cat)
    cct = CategoryCodeType.where(:category => cat).first
  end

  def self.payment_modes_for_cod_payment
    CategoryCode.where(category: CategoryCode::PAYMENT_MODE_TYPE).
                 where(reference_1: CategoryCode::COD_SYSTEM_PAYMENT_MODE_TYPES).
                 where(reference_2: ['Receipt', 'Both']).
                 where(reference_4: "Yes").pluck(:name)
  end

   def self.get_id_for(c=nil, company_id=nil, _name = nil)
    c.present? ? where(:category=> c, :name => _name , :company_id=> category_code_companies(company_id)).last&.id : nil
  end

  def join_refs (cct=nil)
    cct = category_code_type if cct.nil?
    str = " ("
    str = str + reference_1.to_s + "|" if cct.reference_1_desc.present?
    str = str + reference_2.to_s + "|" if cct.reference_2_desc.present?
    str = str + reference_3.to_s + "|" if cct.reference_3_desc.present?
    str = str + reference_4.to_s + "|" if cct.reference_4_desc.present?
    str = str + reference_5.to_s + "|" if cct.reference_5_desc.present?
    str = str.length == 2  ? "" : str[0..-2] +")"
  end
  
  def titleized_name
    name.titleize
  end

  def self.fetch_approval_task
    find_by_name_and_category("Approval","Task").id
  end

  def self.fetch_revision_task
    find_by_name_and_category("Revision","Task").id
  end

  def self.fetch_execute_task
    find_by_name_and_category("Execution","Task").id
  end

  def self.fetch_external_delivery_delay_reason(company_id=nil)
    query = CategoryCode.where(category: "ReasonForDelay").where(company_id: category_code_companies(company_id))
    query.select{|cc| ['yes', 'y', 'true'].include?(cc.reference_1.try(:downcase))}
  end

  def special_check_for_naming
    case category
    when "FuelLocation" then errors.add(:base, "Invalid Location") if City.where('name LIKE ?', name).blank?
    end
  end

  def is_generic_type?
    return false if self.reference_1.nil?
    ['Y','TRUE','YES'].map(&:downcase).include?(self.reference_1.downcase)
  end

  def is_float_type?
    return false if self.reference_1.nil?
    ['Y','TRUE','YES'].map(&:downcase).include?(self.reference_1.downcase)
  end

  def prevent_auto_delivery?
    return false if self.reference_3.nil?
    ['Y','TRUE','YES'].map(&:downcase).include?(self.reference_3.downcase)
  end

  alias_method :require_pickup_request_only?, :prevent_auto_delivery?

  def require_spot?
    return false if self.reference_4.nil?
    ['Y','TRUE','YES'].map(&:downcase).include?(self.reference_4.downcase)
  end

  def require_invoice_for_credit_debit_note?
    return false if self.reference_2.nil?
    ['Y','TRUE','YES'].map(&:downcase).include?(self.reference_2.downcase)
  end

  def require_spot_auth?
    return false if self.reference_5.nil?
    ['Y','TRUE','YES'].map(&:downcase).include?(self.reference_5.downcase)
  end

  def self.list_with_name_for_reference1(c=nil, select_option=true, company_id=nil, _reference_1=nil)
    cct = category_code_type(c)
    list = c.present? ? where(:category => c, :company_id=> category_code_companies(company_id),:reference_1=> _reference_1).map { |c| [c.name + c.join_refs(cct), c.name] } : []
    list.unshift(['Select',nil]) if select_option
    list
  end

  def shipx_customer
    #Ideally we will only have category_code only for shipx_customer only. So, company and shipx_customer should be same
    company&.shipx_customer
  end

  def company_ref(company_id)
    category_code_company_ref.where(company_id: company_id)&.first
  end

  def company_ref_with_config(company_id)
    _company_ref_data = company_ref(company_id)&.data.presence || {}
    retrn = Hash[_company_ref_data.map{|k,v| [k, {"value" => v } ] } ]
    retrn.deep_merge!(company_ref_config(company_id))
  end

  def build_company_ref(company_id)
    _build = category_code_company_ref.new
    _build.company_id = company_id
    _build.data = Hash[company_ref_config(company_id).map{|k,v| [k, nil]}]
    _build
  end

  def company_ref_config(company_id)
    company_ref_config =  get_company_ref_config(company_id)
    company_ref_config.to_a.delete_if do |c|
      next unless c.additional_attributes[:filters].present?
      remove_additional_attribute = c.additional_attributes[:filters].each_with_object(false) do |filter, remove|
        remove = filter[:key].blank? || !self.respond_to?(filter[:key].to_sym) || !self.send(filter[:key]).to_s.send(AdditionalRefConcern::OPERATORS[filter[:oper].to_sym], filter[:value])
        break true if remove
      end
      remove_additional_attribute
    end
    Hash[company_ref_config.map{|x| [x.name, x.additional_attributes.merge({ui_group_name: x.ui_group_name})]}]
  end

  def get_company_ref_config(company_id)
    @company_ref_config ||= AdditionalRefConfig.additional_ref_configs_for_company_and_entity(company_id, 'CategoryCode' ).to_a
  end

  def is_system?
    !new_record? && company_id.nil?
  end

  def self.get_facility_types_for_event_type(event_or_entity_type = nil, user)
    return [] unless event_or_entity_type.present?
    entity_type = event_or_entity_type.split(".")[0]
    facility_types = CategoryCode.where(category: "FacilityType").select { |cc| cc.reference_1.present? && cc.reference_1.split(', ').map(&:to_s).map(&:upcase).map(&:strip).include?(entity_type.to_s.upcase)  } + self.where(category: 'FacilityType', name: "Event Facility")
    facility_types = facility_types.select { |ft| ["Event Facility", "Corporate Office", "Pickup Branch"].include?(ft.name) } if event_or_entity_type.split(".")[1] == Event::MARKET_VEHICLE_REQUEST_CREATED
    facility_types = facility_types.select { |ft| ["Bill Processing", "Bill From/ Bill To", "Event Facility"].include?(ft.name) } if event_or_entity_type.split(".")[1] == Event::CONTRACT_CHARGE_REVISION
    facility_types.compact.uniq.map { |cc| [cc.name, cc.id] }.unshift(['Select', nil])
  end

  def self.get_reason_codes_for_event_type(event_or_entity_type, user)
    current_company_id = user.employed_by_id
    if event_or_entity_type == "Delivery Attempt Failed"
     reason_codes = CategoryCode.list_for(DELIVERY_EXCEPTION_REASON_CODE, true, current_company_id)
    else
     reason_codes = CategoryCode.list_for("OperationalEventReason", true, current_company_id)
    end
    reason_codes.uniq
  end

  private 

  def clear_charge_type_cache
    RatingRule.cache_delete('charge_types')
  end

  def clear_unit_type_cache
    ConsignmentContent.clear_unit_type_cache
  end
  
  def validate_presence_of_category_name_in_default
    query = CategoryCode.where(:company_id =>  [company_id, nil], :category => category, :name => name, :reference_1 => [reference_1,"GENERAL"])
    query = query.where('id != ?', id) if id.present?
    errors.add :category_code, "^Category Name already present in #{reference_1} #{category} . Please use that." if query.present?
  end

  def self.category_code_companies(company)
    [CategoryCode.shipx_customer_for(company)&.id, nil, ""].uniq
  end

  def self.shipx_customer_for(company)
    return nil unless company.present?

    # company is either Company object or id of a company
    company.respond_to?(:shipx_customer) ?
      company.shipx_customer :
      Company.find_by_id(company)&.shipx_customer
  end


end


# == Schema Information
#
# Table name: category_codes
#
#  id          :integer          not null, primary key
#  name        :string(50)
#  creator_id  :integer
#  updater_id  :integer
#  category    :string(40)
#  company_id  :integer
#  description :string(255)
#  reference_1 :string(255)
#  reference_2 :string(255)
#  reference_3 :string(255)
#  reference_4 :string(255)
#  reference_5 :string(255)
#
# Indexes
#
#  index_category_codes_on_category                          (category)
#  index_category_codes_on_category_and_company_id_and_name  (category,company_id,name)
#
