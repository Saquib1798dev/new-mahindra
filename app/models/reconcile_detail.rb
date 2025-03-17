class ReconcileDetail < ActiveRecord::Base
  include AdditionalRefConcern
  include ExtendedProperties
  AUTO_RESOLVED   = 'auto_resolved'
  ERROR           = 'error'
  PENDING         = 'pending'
  RESOLVED        = 'resolved'
  MISSING_IN_FILE = 'missing_in_file'
  IN_PROGRESS     = 'in_progress'
  ALL_STATES      = [AUTO_RESOLVED, ERROR, PENDING, IN_PROGRESS, RESOLVED, MISSING_IN_FILE]
  MATCHED_STATES  = [AUTO_RESOLVED, PENDING, RESOLVED, IN_PROGRESS]
  ERR_REASON_ALREADY_PROCESSED = "Already processed in "
  
  before_save       :set_state_and_reason, :if => Proc.new { |r| r.state.blank? }
  validates         :reconcilable_id, :uniqueness => {:scope => :reconcile_id}, :if => Proc.new { |r| r.reconcilable_id.present? }
  belongs_to        :reconcile,  :class_name => 'Reconciliation', :foreign_key => :reconcile_id
  belongs_to        :reconcilable, :polymorphic => true
  configure_additional_ref [:customer_id, :vendor_id], 'ReconcileDetail', {manage_privileges: :manage_reconcile_detail_additional_ref}
  extend_properties_with      :reconcile_detail_extended_properties, default: { negative_tolerance:  -0.009, positive_tolerance: +0.009  }, participants: :participants

  attr_accessor :original_volume
  
  def update_pervious_record_and_get_status(reconcile_detail=nil)
    return get_state_reason_for_reconcilable if reconcile_detail.blank?
    return [ERROR, "#{ERR_REASON_ALREADY_PROCESSED}#{reconcile_detail.reconcile.try(:file_name)}"]  if reconcile_detail.is_resolved?
    if [PENDING, IN_PROGRESS].include?(reconcile_detail.state)
      reconcile_detail.update_attributes({state: ERROR, reason: "Again trying to Process in #{reconcile.try(:file_name)}", is_closed: true})
    else
      reconcile_detail.update_attributes(remark: "Again uploaded in #{reconcile_id}")
    end
    get_state_reason_for_reconcilable
  end

  def get_state_reason_for_reconcilable
    return [ERROR, "No record found"] if reconcilable.blank?
    return [ERROR, "FOCs are not reconciliable"] if reconcilable.foc?
    return [ERROR, "Record is not in reconciliable state"] if (reconcilable.is_a?(SuppServiceOrderBill) && !reconcilable.delivered?) ||
                        !reconcilable.automatic_charge_computation_required? || !reconcilable.edit_charge?
    can_auto_resolved? ? [AUTO_RESOLVED, nil] : [PENDING, check_reason_for_charge_discrepany]
  end

  def can_auto_resolved?
    return false if reconcilable.blank? || (total_charge.to_f.zero? && reconcilable.total_charge.to_f.zero?)
    return true if total_charge.present? && charges_hash.blank? && reconcilable.total_charge.to_f == total_charge.to_f
    case 
    when reconcilable.respond_to?(:tax_line_item_required?) && reconcilable.tax_line_item_required? && reconcilable.service_tax.present?
    then compare_with_tax_charges
    else total_within_tolerance?
    end    
  end

  def total_within_tolerance?
     charge_difference <= positive_tolerance.to_f && charge_difference >= negative_tolerance.to_f
  end

  def taxable_amount_within_tolerance?
    taxable_amount = (reconcilable.total_charge.to_f - reconcilable.service_tax.to_f)
    diff = (total_charge.to_f - taxable_amount).round(2)
    diff <= positive_tolerance.to_f && diff >= negative_tolerance.to_f
  end

  def participants
    Array.new.tap do |array|
      array << {:role => :customer, :company_id => customer_id}
      array << {:role => :vendor, :company_id => vendor_id}
    end
  end

  def compare_with_tax_charges
    return taxable_amount_within_tolerance? if total_tax.to_f < 0.01
    total_within_tolerance? && (reconcilable.service_tax.to_f == total_tax.to_f)
  end

  def total_tax
    return @total_tax if @total_tax.present?
    tax_des = RatingRule::TAXES + [reconcilable.service].map{|s| [s.rate1_cess1_name, s.rate1_cess2_name, s.rate2_cess1_name, s.rate2_cess2_name]}.flatten.reject(&:blank?).compact.uniq
    @total_tax = charges_hash.select{|k,v| tax_des.compact.uniq.include?(k)}.values.compact.try(:sum).round(2)
  end

  def check_reason_for_charge_discrepany
    return if reconcilable.blank?
    case 
    when reconcilable.contract_id.blank?
      "No Contract"
    when [total_charge.to_f, reconcilable.total_charge.to_f].compact.uniq.size != 1
      "Total Mismatch"
    when total_tax.present? && total_tax.to_f > 0 && reconcilable.service_tax.to_f != total_tax.to_f
      "Tax Mismatch"
    when reconcilable.freight_charge.to_f != self.charge_attrs.try(:[], RatingRule::FREIGHT_CHARGE).to_f
      "Freight Charge Mismatch"
    else
      "Charges Mismatch"
    end
  end

  def reconcilable_total_charge
    reconcilable.try(:total_charge)
  end

  def charge_difference
    (total_charge.to_f - reconcilable_total_charge.to_f).to_f.round(2)
  end

  def total_charge_difference_percentage
    return "NA " if reconcilable_total_charge.to_f.zero?
    ((charge_difference/reconcilable_total_charge)*100).to_f.round(2)
  end

  def reconcilable_freight_charge
    reconcilable.try(:freight_charge) unless reconcilable.is_a?(SuppServiceOrderBill)
  end

  def freight_charge_difference
    charges_hash["freight_charge"].to_f - reconcilable.charge_for("freight_charge").to_f if reconcilable.respond_to?(:charge_for)
  end

  def mismacthed_charge_types
   return @charge_list if @charge_list.present?
   return "" unless reconcilable.respond_to?(:charge_for)
    charge_list = Array.new.tap do |c_list|
    charges_hash.each do |cc, charge|
      c_list << description_for(cc) if charges_hash[cc].to_f != reconcilable.charge_for(cc).to_f
    end
   end
   @charge_list = charge_list.join(", ")
  end

  def description_for(name)
    charge_display_description.detect{|des, dis| des.casecmp(name) == 0 || dis.casecmp(name) == 0}.try(:first)
  end

  def charge_display_description
    return @charge_display_description if @charge_display_description.present?
    fixed_descriptions = RatingRule.charge_types.map { |charge_type, details| [details[:description], charge_type] }.to_h
    Service.all.map{|s| [s.rate1_cess1_name, s.rate1_cess2_name, s.rate2_cess1_name, s.rate2_cess2_name]}.flatten.reject(&:blank?).compact.uniq.map{|d| fixed_descriptions[d] = d}
    @charge_display_description = fixed_descriptions
  end

  Request::ROAD_VOLUME_MEASURES.each do |to_measure|
    uom = to_measure.downcase 
    define_method("volume_in_#{uom}") {
      return 0.0 if volume.blank? || volume_measure.blank?
      v_measure = TranstechHelper.dimension_uom_for(volume_measure.upcase)
      to_m = TranstechHelper.dimension_uom_for(to_measure).presence
      TranstechHelper.convert_volume(v_measure, volume, to_m, shipx_customer&.use_acft)
    }
  end
  
  Request::ROAD_WEIGHT_MEASURES.each do |to_measure|
    uom = to_measure.downcase

    define_method("weight_in_#{uom}") {
      return 0.0 if weight.blank? || weight_measure.blank?
      TranstechHelper.convert_weight(weight_measure.presence, weight, to_measure)
    }

    define_method("billable_weight_in_#{uom}") {
      return 0.0 if billable_weight.blank? || billable_weight_measure.blank?
      TranstechHelper.convert_weight(billable_weight_measure.presence, billable_weight, to_measure) 
    }
  end


  def reconcilable_references
    ref = []
    ref << {"Ref1" => reconcilable_ref1} if reconcilable_ref1.present?
    ref << {"Ref2" => reconcilable_ref2} if reconcilable_ref2.present?
    ref << {"Ref3" => reconcilable_ref3} if reconcilable_ref3.present?
    ref
  end

  def charges_hash
    return {} if charge_attrs.blank?
    Rails.logger.info "Invoice Trigger 045 Inside charges_hash invoice start: #{charge_attrs.inspect}"
    ActiveSupport::JSON.decode(charge_attrs)
  end

  def charge_references
    ref = []
    ref << {"Charge Ref1" => charge_ref1} if charge_ref1.present?
    ref << {"Charge Ref2" => charge_ref2} if charge_ref2.present?
    ref << {"Charge Ref3" => charge_ref3} if charge_ref3.present?
    ref
  end

  def resolve_with_error_handling(attrs={})
    begin
      resolve!(attrs)
    rescue Exception => e
       errors.add(:base, e.message)
       false
    end
  end

  def mark_as_in_progress_with_error_handling(attrs={})
    begin
      update_attributes!(attrs)
    rescue Exception => e
       errors.add(:base, e.message)
       false
    end
  end

  def resolve!(attrs={})
    ReconcileDetail.transaction do
      self.update_attributes(attrs) if attrs.present?
      description = "Reconciled #{reconcile.invoice_type.try(:titleize)} Charge:- #{total_charge.to_f} ( #{reconcile.file_name} ) "
      description += "Total Charge:- #{total_tax.to_f > 0.00 ? (reconcilable_total_charge.to_f - reconcilable.service_tax.to_f) : reconcilable_total_charge.to_f}"
      create_reconciled_event({description: description})
      move_to_invoice if can_move_to_invoice?
      true
    end
  end

  def create_reconciled_event(attrs, event_type=Event::RECONCILED)
    _reconcilable = reconcilable.is_a?(SuppServiceOrderBill) ? reconcilable.supplementary_service_order : reconcilable
    emr_id = EventMasterRecord.find_by_entity_type_and_name(_reconcilable.class.name, event_type).try(:id)
    return false if emr_id.blank?
    _reconcilable.events.create!(:creator_id => attrs[:creator_id] || updater_id,
                        :event_type => event_type,
                        :event_master_record_id => emr_id,
                        :occurred_at => attrs[:occurred_at].presence || Time.now,
                        :reported_by => attrs[:reported_by],
                        :location_type => attrs[:location_type].presence,
                        :event_location => attrs[:event_location],
                        :event_location_facility_id => attrs[:event_location_facility_id],
                        :description => attrs[:description])
  end

  def can_move_to_invoice?
    invoice_number.present? && invoice_date.present? && reconcilable.try(:invoice_id).present? && reconcilable.edit_charge?
  end

  def move_to_invoice
    return nil unless can_move_to_invoice?
    TransportOrder.transaction do
      target_invoice = Invoice.fetch_or_create_from_transport_order(reconcilable, {number: invoice_number, invoice_date: invoice_date}, true)
      reconcilable.transfer_to_invoice!(target_invoice)
    end
  end

  def find_duplicate_reconcile_details_for(reconcilable=nil)
    reconcilable_id = reconcilable.try(:id).presence || self.reconcilable_id
    return nil if reconcilable_id.blank?
    ReconcileDetail.where(reconcilable_id: reconcilable_id, add_on: false).where("reconcile_id != ?", self.reconcile_id).last
  end

  def set_state_and_reason
    self.state, self.reason = update_pervious_record_and_get_status(find_duplicate_reconcile_details_for)
    self.is_closed, self.can_recompute = false, true if [PENDING, IN_PROGRESS].include?(self.state)
    self.is_resolved = true if [AUTO_RESOLVED, RESOLVED].include?(self.state)
    update_transport_order_extension if self.is_resolved
  end

  def update_transport_order_extension
    reconcilable.create_or_update_transport_order_extension!(last_successful_reconciliation_date: updated_at, last_successful_reconciliation_state: state) if reconcilable.is_a?(TransportOrder)
  end

  def contract
    reconcilable.contract if reconcilable.respond_to?(:contract)
  end

  def lane
    reconcilable.rating_rule.try(:lane) if reconcilable.respond_to?(:rating_rule)
  end

  def reconcilable_contract_and_lane_name
     lane.present? ? "#{contract.try(:name)} (#{lane.try(:name)})" : contract.try(:name)
  end

  def reconcilable_invoice
    reconcilable.invoice
  end

  def reconcilable_service_name
    reconcilable.try(:provided_service_option).try(:name)
  end

  def customer_id
    self.reconcile.try(:customer_id)
  end

  def vendor_id
    self.reconcile.try(:vendor_id)
  end

  def customer
    Company.where(id: customer_id).last
  end

  def vendor
    Company.where(id: vendor_id).last
  end

  def shipx_customer
    @shipx_customer ||= (vendor.try(:shipx_customer?) && vendor).presence ||
                        (customer.try(:shipx_customer?) && customer).presence ||
                         vendor.try(:shipx_customer).presence ||
                         vendor.try(:shipx_customer).presence ||
                         vendor.presence || customer.presence
    @shipx_customer
  end

  def reconcilable_other_charges
    reconcilable_total_charge.to_f  - reconcilable_freight_charge.to_f - reconcilable.service_tax.to_f
  end

  def other_charges
    total_charge.to_f  - charges_hash["freight_charge"].to_f - total_tax.to_f
  end

  def is_selectable_for_bulk_reconcile(diff_amt, diff_amt_percentage)
    diff_amt            = diff_amt.split(",") if diff_amt.present?
    diff_amt_percentage = diff_amt_percentage.split(",") if diff_amt_percentage.present?
    (diff_amt_percentage.present? && diff_amt_percentage.last.to_f >= total_charge_difference_percentage && total_charge_difference_percentage >= diff_amt_percentage.first.to_f) ||
    (diff_amt.present? && diff_amt.last.to_f >= charge_difference && charge_difference >= diff_amt.first.to_f )
  end

  def display_reference_number
    reference_number
  end

  private

end

# == Schema Information
#
# Table name: reconcile_details
#
#  id                      :integer          not null, primary key
#  reconcile_id            :integer
#  reconcilable_id         :integer
#  reconcilable_number     :string(255)
#  reconcilable_type       :string(25)
#  state                   :string(30)
#  is_closed               :boolean          default(TRUE)
#  add_on                  :boolean          default(FALSE)
#  is_resolved             :boolean          default(FALSE)
#  total_charge            :decimal(12, 3)
#  weight                  :decimal(12, 3)
#  billable_weight         :decimal(12, 3)
#  weight_measure          :string(15)
#  billable_weight_measure :string(25)
#  invoice_number          :string(35)
#  vehicle_number          :string(15)
#  vehicle_type            :string(255)
#  product_category        :string(255)
#  truck_category_id       :integer
#  no_of_units             :integer
#  charge_attrs            :text
#  reconcilable_ref1       :string(255)
#  reconcilable_ref2       :string(255)
#  reconcilable_ref3       :string(255)
#  charge_ref1             :string(255)
#  charge_ref2             :string(255)
#  charge_ref3             :string(255)
#  reason                  :string(255)
#  remark                  :string(255)
#  notes                   :string(255)
#  creator_id              :integer
#  updater_id              :integer
#  created_at              :datetime
#  updated_at              :datetime
#  invoice_date            :datetime
#  can_recompute           :boolean
#  reconcile_reason_code   :string(255)
#  volume                  :decimal(12, 3)
#  volume_measure          :string(15)
#  start_time              :datetime
#  user_assigned           :string(255)
#  reference_number        :string(255)
#
