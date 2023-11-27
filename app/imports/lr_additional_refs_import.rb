class LrAdditionalRefsImport < BaseImport
  FIELDS = { 'service_provider_id'       => {title: 'BA', modifier: proc{|i,x,v| i.get_vendor_id(x, x)}, mandatory: true, primary: true},
             'number'                    => {title: 'LRNumber', mandatory: true},
             'id'                        => {title: 'LRId', modifier: proc{|i,x,v| i.get_lr_id(v['number'], v['service_provider_id'])}, primary: true},
             'current_user_id'           => {modifier: proc{|i,x,v| i.file_upload_user_id}}
           }

  CONFIG = { model:                  TransportOrder, 
             type:                   :transaction, 
             dynamic_fields:         true,
             dbaction:               :update,
             custom_update_action:   :upload_additional_refs
           }

  def get_vendor_id(id_or_code, name)
    creator_company.present? && creator_company.get_vendor_id_for(sanitize_xlsx_str(id_or_code), name, true)
  end

  def get_lr_id(number, sp_id)
    get_lr(number, sp_id).try(:id)
  end

  def get_lr(number, sp_id)
    return nil unless number.present? && sp_id.present?
    s_number = TranstechHelper.sanitize_xlsx_str(number)
    lr = TransportOrder.where(number: s_number, service_provider_id: sp_id).uncanceled.all
    lr = TransportOrder.where(invoice_number: "Lr# " + s_number, service_provider_id: sp_id).uncanceled.all unless lr.size == 1
    lr.size == 1 ? lr.first : nil
  end

  def upload_additional_refs(primary_hash, data_object, live_run)
    attrs, error = data_object[:header].except(:missing_value_fields).with_indifferent_access, nil
    to = TransportOrder.find_by_id (attrs["id"]) if attrs["id"].present?
    current_user = User.find(attrs["current_user_id"])
    data = process_additional_ref_data(attrs, to)
    raise APIError.new(message: "At least one additional ref column should be specified") if data.blank?
    _to = to&.master_lr 
    _to = to if _to.blank?
    raise APIError.new(message: "Unable to Process", status: APIError::RecordNotFound) if !_to.present? 
    if current_user.has_access?(_to) || current_user.has_access?(to)
      raise APIError.new(message: "Permission required to update additional refs") if _to&.respond_to?(:can_user_manage_additional_ref?) && !_to.can_user_manage_additional_ref?(current_user)
      if _to.respond_to?(:additional_ref) 
        update_additional_refs(data, _to, current_user)
      else
        raise APIError.new(message: "Additional Refs not found for this TransportOrder", status: APIError::RecordInvalid) 
      end 
    else
      raise APIError.new(message: "Access denied ", status: APIError::RecordInvalid)
    end

  end

  def update_additional_refs(data, to, current_user)
    additional_ref = to.additional_ref
    additional_ref = to.build_additional_ref_for_company unless additional_ref.present?
    additional_ref.current_user_id = current_user.try(:id)
    additional_ref.data = data
    if !additional_ref.save
        raise APIError.new(message: additional_ref.errors.full_messages.map(&:inspect).join(', '), status: APIError::RecordInvalid)
    end
  end

  private
  def process_additional_ref_data(attrs, lr)
    new_hash = {}
    attrs.map do |k,v|
      next unless k.to_s.starts_with?("Ref.")
      key = k.to_s.gsub(/^Ref\./, "")
      config = lr.additional_ref_config if lr.present? && lr.respond_to?(:additional_ref_config)
      santized_key = config.present? && config.keys.detect { |ref_name|  [key.to_s.downcase, key.to_s.downcase.gsub!(/[\s\t]/,'-'), key.to_s.downcase.gsub!(/[\s\t]/,'_')].include?(ref_name.to_s.titleize.downcase) }.presence || key&.sanitize_for_xml_json_key!
      new_hash[santized_key] = v if santized_key.present?
    end
    new_hash
  end
end