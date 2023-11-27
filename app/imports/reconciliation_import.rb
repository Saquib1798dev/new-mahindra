class ReconciliationImport < BaseImport
  FIELDS = { 'reconcilable_number'      => {title: 'Number', modifier: proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)&.strip}},
             'reconcilable_type'        => {title: 'Type'},  #Not direct match to reconcilable_detail's reconcilable_type
             'reference_number'         => {title: 'Reference Number', modifier: proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)&.strip}},
             'invoice_number'           => {title: 'Invoice Number'},
             'invoice_date'             => {title: 'Invoice Date'},
             'total_charge'             => {title: 'Total Charge', modifier: proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x).try(:gsub,',','')}},
             'weight'                   => {title: 'Weight'},
             'weight_measure'           => {title: 'Weight Measure'},
             'billable_weight'          => {title: 'Billable Weight'},
             'billable_weight_measure'  => {title: 'Billable Weight Measure'},
             'volume'                   => {title: 'Volume'},
             'volume_measure'           => {title: 'Volume Measure'},
             'vehicle_number'           => {title: 'Vehicle Number'},
             'vehicle_type'             => {title: 'Vehicle Type'},
             'product_category'         => {title: 'Product Category'},
             'no_of_units'              => {title: 'No of Units'},
             'reconcilable_ref1'        => {title: 'Ref1'},
             'reconcilable_ref2'        => {title: 'Ref2'},
             'reconcilable_ref3'        => {title: 'Ref3'},
             'charge_ref1'              => {title: 'Charge Ref1'},
             'charge_ref2'              => {title: 'Charge Ref2'},
             'charge_ref3'              => {title: 'Charge Ref3'},
             'recompute_charges'        => {title: 'Recompute Charges', type: :boolean},
           }

  CONFIG = { model:                 ReconcileDetail, 
             type:                  :transaction, 
             dbaction:              :create_or_update,
             custom_update_action:  :process_data,
             dynamic_fields:        true
           }

  def self.column_titles
    fixed_column_titles  +  charge_display_description.to_a
  end

  def self.charge_display_description
    return @charge_display_description if @charge_display_description.present?
    fixed_descriptions = RatingRule.charge_types.map { |charge_type, details| [details[:description], charge_type] }.to_h
    Service.all.map{|s| [s.rate1_cess1_name, s.rate1_cess2_name, s.rate2_cess1_name, s.rate2_cess2_name]}.flatten.reject(&:blank?).compact.uniq.map{|d| fixed_descriptions[d] = d}
    @charge_display_description = fixed_descriptions
  end

  def field_name_for_description(name)
    ReconciliationImport.charge_display_description.detect{|des, dis| des.casecmp(name) == 0 || dis.casecmp(name) == 0}.try(:last)
  end

  def process_data(primary_hash, data_object, live_run)
    attrs, error = data_object[:header].except(:missing_value_fields), nil
    get_reconcile
    raise APIError.new(message: "Unable to Process", status: APIError::RecordInvalid) if @reconcile.blank?
    raise APIError.new(message: "Number or Reference Number is Mandatory", status: APIError::RecordInvalid) if (attrs['reconcilable_number'].blank? && attrs['reference_number'].blank?)

    raise APIError.new(message: "Volume Measure is not Valid.", status: APIError::RecordInvalid) if attrs['volume_measure'].present? && !Request::ROAD_VOLUME_MEASURES.include?(attrs['volume_measure'].upcase)
    raise APIError.new(message: "Wt Measure is not Valid.", status: APIError::RecordInvalid) if attrs['weight_measure'].present? && !Request::ROAD_WEIGHT_MEASURES.include?(attrs['weight_measure'].capitalize)
    raise APIError.new(message: "Billable Wt Measure is not Valid.", status: APIError::RecordInvalid) if attrs['billable_weight_measure'].present? && !Request::ROAD_WEIGHT_MEASURES.include?(attrs['billable_weight_measure'].capitalize)

    raise APIError.new(message: error, status: APIError::RecordInvalid) if error.present?
    process_for_reconcile_details(get_reconcilable(attrs['reconcilable_number'], attrs['reference_number'], attrs['reconcilable_type']), get_attributes(attrs))
  end

  def get_reconcilable(number, reference_number, reconcilable_type)
    @reconcile.get_reconcilable_hash_by(number, reference_number, reconcilable_type)
  end

  def process_for_reconcile_details(reconcilable_hash, attrs)
    if reconcilable_hash.blank?
      @reconcile.process_reconcile_details(attrs)
      raise APIError.new(message: "Unable to fetch record", status: APIError::RecordInvalid)
    else
      @reconcile.find_duplicate_reconcile_details_for(reconcilable_hash[:act_rec], true)
      @reconcile.process_reconcile_details(attrs, reconcilable_hash)
    end
  end

  private

  def get_reconcile
    @reconcile ||= Reconciliation.find_by_file_upload_id(@file_uploader.id)
  end

  def get_attributes(attrs)
    attrs['reconcilable_number'] = attrs['reconcilable_number'].presence || attrs['reference_number'].presence
    data = process_additional_ref_data(attrs)
    charge_attrs, data_attrs, fields = {}, {}, FIELDS.keys

    h ={}; FIELDS.map{|k, v| h[k] = v.values&.first}
    attrs.each do |k, v|
      data_attrs[h.key(k).to_sym] = v if h.values.include?(k)
    end

    attrs.each do |k, v|
      desc = ReconciliationImport.charge_display_description.detect{|des, dis| des.casecmp(k) == 0 || dis.casecmp(k) == 0}.try(:last)
      desc.present? ? charge_attrs[desc] = unit_and_total_charge(desc, TranstechHelper.sanitize_xlsx_str(v).try(:gsub,',','').to_f).last : (data_attrs[k.to_sym] = v if fields.include?(k))
    end
    data_attrs[:charge_attrs] = ActiveSupport::JSON.encode(charge_attrs) if charge_attrs.present?
    data_attrs[:total_charge] = (attrs['total_charge'].presence || charge_attrs.try(:values).map(&:to_f).sum).to_f.round(2)
    data_attrs[:truck_category_id] = TruckCategory.find_by_name(data_attrs[:vehicle_type]).try(:id) if data_attrs[:vehicle_type].present?
    data_attrs[:recompute_charges] = ['y', 'yes', 'true'].include?(attrs['recompute_charges'].to_s.downcase)
    data_attrs.merge!(:additional_ref_attributes => {data: data })
    data_attrs
  end

  def process_additional_ref_data(attrs)
    new_hash = {}
    attrs.map do |k,v|
      next unless k.to_s.starts_with?("Ref.")
      key = k.to_s.gsub(/^Ref\./, "")
      santized_key = key&.sanitize_for_xml_json_key!
      new_hash[santized_key] = v if santized_key.present?
      attrs.delete(k)
    end
    new_hash
  end
end
