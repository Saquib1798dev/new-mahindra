class ContractImport < BaseImport
    FIELDS = {
    'name'                                     => { title: 'ContractName', mandatory: true,  primary: true},
    'customer_id'                              => { title: 'ServiceReceiver', mandatory: true, primary: true, modifier: proc{|i,x,v| i.get_customer_id(x)}},
    'vendor_id'                                => { title: 'ServiceProvider', mandatory: true, primary: true, modifier: proc{|i,x,v| i.get_service_provider_id(x) }},
    'creator_company_id'                       => { modifier: proc{|i,x,v| i.creator_company_id} },
    'creator_id'                               => { modifier: proc{|i,x,v| i.file_upload_user_id} },
    'internal_order_id'                        => { title: 'InternalOrderNumber', modifier: proc{|i,x,v| i.get_internal_order_id(v['customer_id'],x)}},
    'original_shipper_name'                    => { title: 'OriginalCustomer'},
    'original_shipper_id'                      => {modifier: proc{|i,x,v| i.get_shipper_id(v['original_shipper_name'])}},
    'original_shipper_group_id'                => { title: "Original Customer Group", modifier: proc{|i,x,v| i.get_company_group_id(x, v['original_shipper_id'])}},
    'category'                                 => { title: 'Category', modifier: proc{|i,x,v| i.get_category(x, CategoryCode::CONTRACT, i.creator_company_id)}},
    'priority'                                 => { title: 'Priority', modifier: proc{|i,x,v| v['priority'].presence || 10 }, type: :integer},
    'start_date'                               => { title: 'StartDate', type: :date, mandatory: true},
    'end_date'                                 => { title: 'EndDate', type: :date, mandatory: true},
    'inherited_from_contract_id'               => { title: 'InheritedContractId', type: :integer},
    'additional_charge_inherited_from_contract_id'  => { title: 'AdditionChargesInheritedContractId',type: :integer},
    'lane_name'                                => { title: 'LaneName'},
    'lane_id'                                  => {modifier: proc{|i,x,v| i.get_lane_id(v['lane_name'])}},
    'provided_service_option_id'               => { title: 'ServiceName', mandatory: true, modifier: proc{|i,x,v| i.get_pso_id(x)}},
    'defined_by'                               => { title: 'DefinedBy', modifier: proc{|i,x,v| i.get_defined_by(x, v['provided_service_option_id'])}},
    'payment_mode'                             => { title: 'PaymentMode', modifier: proc{|i,x,v| i.get_payment_mode(x)}},
    'payment_terms'                            => { title: 'paymentTerms', modifier: proc{|i,x,v| i.get_category(x, CategoryCode::PAYMENT_TERMS, i.creator_company_id)}},
    'invoice_from_id'                          => { title: 'InvoiceFrom', modifier: proc{|i,x,v| i.get_invoice_from_id(x)}},
    'invoice_to_id'                            => { title: 'InvoiceTo', modifier: proc{|i,x,v| i.get_invoice_to_id(x)}},
    'calendar_id'                              => { title: 'CalendarName', modifier: proc{|i,x,v| i.get_calendar_id(x)}},
    'when_to_invoice'                          => { title: 'WhenToInvoice', modifier: proc{|i,x,v| i.get_when_to_invoice(x)}},
    'when_to_provision'                        => { title: 'WhenToProvision', modifier: proc{|i,x,v| i.get_when_to_provision(x)}},
    'invoice_group'                            => { title: 'InvoiceGroup'},
    'invoice_print_group'                      => { title: 'InvoicePrintLayout', modifier: proc{|i,x,v| i.get_invoice_print_group(x)}},
    'billing_cycle_period'                     => { title: 'BillingCyclePeriod', modifier: proc{|i,x,v| i.get_billing_cycle_period(x, v['defined_by'])}},
    'billing_cycle_number_of_invoices_in_the_period' => { title: 'NumberOfInvoicesInThePeriod', type: :integer},
    'billing_cycle_starting_day'               => { title: 'StartingDay', modifier: proc{|i,x,v| i.get_billing_cycle_start_day(x) }},
    'billing_cycle_starting_date'              => { title: 'StartingDate', type: :integer},
    'pod_destination_facility_id'              => { title: 'PodDestinationFacility', modifier: proc{|i,x,v| i.get_customer_or_vendor_facility_id(x)}},
    'bill_processing_facility_id'              => { title: 'BillProcessingFacility', modifier: proc{|i,x,v| i.get_customer_or_vendor_facility_id(x)}},
    'accounting_facility_id'                   => { title: 'AccountingFacility', modifier: proc{|i,x,v| i.get_customer_or_vendor_facility_id(x)}},
    'is_shipper_risk'                          => { title: 'ShipperRisk', type: :boolean},
    'cost_center'                              => { title: 'CostCenter'},
    'profit_center'                            => { title: 'ProfitCenter'},
    'business_area'                            => { title: 'BusinessArea'},
    'credit_days'                              => { title: 'CreditDays', type: :integer},
    'free_hours_per_day'                       => { title: 'FreeHours',  type: :decimal},
    'notes'                                    => { title: 'Notes'},
    'is_taxable'                               => { title: 'TaxApplicable', type: :boolean},
    'contract_type'                            => { modifier: proc{|i,x,v| i.get_contract_type}},
    'is_customer_contract'                     => {modifier: proc{|i,x,v| v['contract_type'] == CUSTOMER}},
    'is_vendor_contract'                       => {modifier: proc{|i,x,v|  v['contract_type'] == VENDOR}}
    }
  
    CONFIG = { model: Contract, type: :transaction, dbaction: :create_or_update, row_modifiers: [proc {|i, v| i.row_modifier(v)}]}
  
    def get_customer_id(id_or_code)
      return if creator_company.blank?
      _id = [creator_company.id.to_s, creator_company.name.downcase, creator_company.code.downcase].include?(id_or_code.to_s.downcase) ? creator_company.try(:id) : creator_company.get_primary_customer_id_for(sanitize_xlsx_str(id_or_code),sanitize_xlsx_str(id_or_code) , true)
      @customer = Company.find_by_id(_id) if _id.present?
      return _id
    end
    
    def get_company_group_id(name, original_shipper_id)
      return if creator_company.blank? || original_shipper_id.present?
      company_group = CompanyGroup.where(company_type: CUSTOMER, holder_id: creator_company.try(:id), name: name).first
      company_group.try(:id)
    end

    def get_service_provider_id(id_or_code)
      return if creator_company.blank?
      _id = [creator_company.id.to_s, creator_company.name.downcase, creator_company.code.downcase].include?(id_or_code.to_s.downcase) ? creator_company.try(:id) : creator_company.get_vendor_id_for(sanitize_xlsx_str(id_or_code),sanitize_xlsx_str(id_or_code), false)
      @service_provider = Company.find_by_id(_id) if _id.present?
      return _id
    end

    def get_internal_order_id(c_id,number)
      creator_company.find_valid_customer_internal_order({customer_id: c_id, number: number}).last.try(:id)
    end

    def get_shipper_id(id_or_code)
      return if id_or_code.blank? || @service_provider.try(:id) == creator_company_id #passing as nil for customer contract
      @customer.get_primary_customer_id_for(sanitize_xlsx_str(id_or_code), sanitize_xlsx_str(id_or_code), true) if @customer.present?
    end
  
    def get_category(str, category_code, c_id, with_id=false)
      return nil if str.nil?
      CategoryCode.list_for(category_code, false, c_id, with_id).map{|k,v| v if k.downcase == str.downcase}.compact.first
    end
  
    def get_lane_id(lane_name)
      return nil if lane_name.blank?
      lanes = creator_company.contract_lane_list_like(lane_name).last.try(:id)
    end
  
    def get_pso_id(code)
      return nil if code.blank?
      _pso = provided_service_options.select { |ps| ps.name.match(Regexp.new(Regexp.escape(sanitize_xlsx_str(code).to_s.strip.gsub(/\s+/, " ")).gsub(/\\ /, "\\s+"), true)) }.compact
      _pso = _pso.select{|ps| ps.name.downcase == code.downcase} if _pso.size > 1
      _pso.size == 1 ? _pso.first.id : nil
    end
  
    def get_defined_by(name, pso_id)
      if name.blank?
        provided_service_options.detect{|pso| pso.id == pso_id}.try(:is_full_load_service?) ? Contract::DEFINED_BY_TRUCK : Contract::DEFINED_BY_CONSIGNMENT
      else
        Contract::DEFINED_BY_OPTIONS.detect{|c| c.try(:downcase) == name.try(:downcase).try(:underscorize) }.presence
      end
    end
  
    def get_payment_mode(in_value)
      return if in_value.blank?
      _payment_mode = Lr::PAYMENT_MODE.detect { |pm| pm.downcase == in_value.try(:downcase).try(:underscorize) }
    end
      
    def get_invoice_from_id(term)
      return nil if term.blank?
      invoice_from = invoice_from_facilities.detect{ |f| [f.id.to_s, f.code.try(:downcase), f.name.try(:downcase)].include?(term.try(:downcase)) } 
      return invoice_from.try(:id)
    end
  
    def get_invoice_to_id(term)
      return nil if term.blank?
      invoice_to = invoice_to_facilities.detect{ |f| [f.id.to_s, f.code.try(:downcase), f.name.try(:downcase)].include?(term.try(:downcase)) }
      return invoice_to.try(:id)
    end
  
    def get_calendar_id(term)
      creator_company.calendars.detect{|c| c.name.try(:downcase) == term.try(:downcase) }.try(:id)
    end
    
    def get_when_to_invoice(term)
      Contract::ALL_WHEN_TO_INVOICE_OPTIONS.detect{|c| c.try(:downcase) == term.try(:downcase) }.presence
    end
  
    def get_when_to_provision(term)
      Contract::WHEN_TO_PROVISION_OPTIONS.detect{|c| c.try(:downcase) == term.try(:downcase) }.presence
    end
  
    def get_invoice_print_group(term)
      CustomTemplate.references([creator_company_id, @service_provider.try(:id), @customer.try(:id)], 'print', 'invoice_print').detect{|c| c.try(:downcase) == term.try(:downcase) }.presence
    end
  
    def get_billing_cycle_period(term, defined_by)
      (defined_by == Contract::DEFINED_BY_ATTACHED_VEHICLE ? Contract::ATTACHED_VEHICLE_BILLING_CYCLE_PERIODS : Contract::BILLING_CYCLE_PERIODS).detect{|c| c.try(:downcase) == term.try(:downcase) }.presence
    end
  
    def get_billing_cycle_start_day(str)
      return 1 if str.blank?
      Contract::BILLING_CYCLE_STARTING_DAY.detect{|k,v| v if k.downcase == str.downcase}.try(:last).presence || 1
    end
  
    def get_customer_or_vendor_facility_id(term)
      return nil if term.blank?
      customer_or_vendor_facilities.detect{|f| [f.id.to_s, f.name.try(:downcase), f.code.try(:downcase)].include?(term.try(:downcase))}.try(:id)
    end
  
    def get_contract_type
      return CUSTOMER if @service_provider.try(:id) == creator_company_id
      return VENDOR if @customer.try(:id) == creator_company_id
    end

    def row_modifier(values)
      values['customer_id'], values['vendor_id'] = nil, nil unless [values['customer_id'], values['vendor_id']].include?(creator_company_id)
      c = Contract.where(name: values['name'], customer_id: values['customer_id'], vendor_id: values['vendor_id']).last.try(:id)
      values['when_to_invoice'] = Contract::WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD if values['when_to_invoice'].blank? && c.blank?
      values['when_to_provision'] = Contract::WHEN_TO_PROVISION_OPTION_DELIVERED if values['when_to_provision'].blank? && c.blank?
      values['billing_cycle_number_of_invoices_in_the_period'] = 1 if values['billing_cycle_number_of_invoices_in_the_period'].blank? && c.blank?
      values['billing_cycle_starting_date'] = 1 if values['billing_cycle_starting_date'].blank? && c.blank?
      values['billing_cycle_period'] = Contract::BILLING_CYCLE_PERIOD_MONTHLY  if values['billing_cycle_period'].blank? && c.blank?
      values['is_shipper_risk'] = false if values['is_shipper_risk'].blank? && c.blank?
      values['inherited_from_contract_id'] = values['inherited_from_contract_id'].to_i if values['inherited_from_contract_id'].present?
      values['additional_charge_inherited_from_contract_id'] = values['additional_charge_inherited_from_contract_id'].to_i if values['additional_charge_inherited_from_contract_id'].present?
    end
  
    private
    def provided_service_options
      return [] unless @service_provider
      @provided_service_options = @service_provider.provided_service_options.includes(service_option: :service) + @service_provider.provided_supplementary_service_options.includes(service_option: :service)
      @provided_service_options = @provided_service_options.reject(&:is_disabled?)
    end
  
    def invoice_from_facilities
      return [] if @service_provider.blank?
      @invoice_from_facilities = @service_provider.facilities.where(is_invoice_facility: true).all
    end
  
    def invoice_to_facilities
      return [] if @customer.blank?
      @invoice_to_facilities = @customer.facilities.where(is_invoice_facility: true).all
    end
  
    def customer_or_vendor_facilities
      return [] if @service_provider.blank? || @customer.blank?
      Facility.where(company_id: [@customer.try(:id), @service_provider.try(:id)]).sort_by { |f| f.is_invoice_facility? ? 0 : 1 }
    end
end