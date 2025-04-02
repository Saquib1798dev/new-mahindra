class ChargeLineItem < ActiveRecord::Base
  # stampable

  belongs_to    :chargeable, :polymorphic => true
  belongs_to    :rating_rule
  has_many      :content_charge_lines, dependent: :destroy
  has_many      :contents, through: :content_charge_lines
  attr_accessor :read_only,  :fixed, :notes_ref
  #acts_as_list  :scope => :chargeable,  :column => 'sequence_number'

  # for backward compatibility.. 
  # def quote_service_provider_response_id;     response_id;     end
  # def quote_service_provider_response_id=(v); response_id=(v); end
  # def quote_service_provider_response;        response;        end 

  validates_presence_of       :description
  # validates_numericality_of :applicable_tax_rate, :greater_than_or_equal_to => 0
  # validates_numericality_of :units, :greater_than_or_equal_to => 0
  # validates_numericality_of :unit_charge, :greater_than => 0
  #validates_numericality_of   :total_charge, :greater_than_or_equal_to => 0
  validate                    :validate_total_charge
  before_save                 :blank_out_rating_rule_if_required

  REFERENCABLE_TRANSPORT_ORDER_TYPES = ["Lr", "TripOrder", "Manifest"]

  def units
    self.unit_measure == Request::TRUCKS ? read_attribute(:units).round : read_attribute(:units)
  end

  def display_description
    RatingRule.charge_type_descriptions[description]
  end

  def sequence_index
    id.present? ? id : sequence_number
  end

  def fixed
    unit_measure == RatingRule::ABSOLUTE && description != RatingRule::FREIGHT_CHARGE
  end

  def read_only
   (rating_rule_id.present? && 
    unit_charge.to_f > 0.0 &&
    description != TransportOrder::SHIPMENT_MINIMUM_CHARGE[:description]) || 
    is_tax_line? || 
    chargeable.is_a?(Challan) && chargeable.request.present?  && chargeable.request.spot_authorization_required? && freight_charge?
  end
  
  def units_verified?
    units == estimated_units
  end

  def unit_charge_verified?
    rating_rule_id.present?
  end

  def percentage_based_charge?
    [RatingRule::PERCENTAGE, RatingRule::PERCENTAGE_OF_FREIGHT].include?(unit_measure) && rating_rule.try(:forward_transportation_charges_per_unit).to_f > 0
  end

  def apply_cost_plus?
    rating_rule_id && total_charge.to_f == 0 && !percentage_based_charge?
  end

  def recompute_after_cost_plus?
    rating_rule_id.present? && total_charge.to_f == 0 && percentage_based_charge? 
  end

  def has_pending_active_revision_request?
    chargeable.respond_to?(:has_pending_active_revision_request?) ? chargeable.has_pending_active_revision_request?(self) : false
  end

  def service_tax?
    description == RatingRule::SERVICE_TAX
  end

  def gst_tax?
    RatingRule::GST_TAXES.include?(description)
  end

  def apply_cost_plus_percentage?
    freight_charge?
  end

  def freight_charge?
    description == RatingRule::FREIGHT_CHARGE
  end

  def display
    [id, description, total_charge, rating_rule_id]
  end

  def display_relevant
    display if total_charge > 0 || rating_rule_id
  end

  def payable?(company)

    return false if  chargeable.try(:mediator_id).present? && 
                        chargeable.mediator_id == company.id &&
                        ChargeHelperMethods.mediator_charge?(description)
    true
  end

  def receivable?(company)
    return false if chargeable.try(:mediator_id).present? && 
                      chargeable.mediator_id != company.id &&
                      ChargeHelperMethods.mediator_charge?(description)
    true
  end

  def review_required_by_rule?
    rating_rule.try(:is_review_required?)
  end

  def manually_updated?
    return false if is_tax_line?
    created_at != updated_at
  end

  def is_penalty
    return RatingRule.penalties.include?(description)
  end

  def charges_per_unit
    rating_rule.try(:forward_transportation_charges_per_unit)
  end

  def print_currency_code
    self.try(:chargeable).try(:service_provider).try(:shipx_customer).try(:currency_code)
  end
  def find_transport_order_reference
    return nil if notes.blank?
    return nil unless notes.start_with?('Ref#')
    sanitized_notes = notes.gsub("Ref#", "") if notes.start_with?('Ref#')
    if sanitized_notes.present?
      notes_arr = sanitized_notes.split("/")
      to_ref = notes_arr[1]&.to_i if notes_arr.present?
      if to_ref.present? && chargeable.present? && ChargeLineItem::REFERENCABLE_TRANSPORT_ORDER_TYPES.include?(notes_arr&.first)
        case
        when chargeable.is_a?(TripOrder)
          return to_ref if chargeable&.lrs.detect{|lr| lr&.id == to_ref}.present?
        when (chargeable.is_a?(Challan) || chargeable.is_secondary) && chargeable.requestable_for_billing.present? && chargeable.requestable_for_billing.is_a?(Manifest)
          return to_ref if chargeable&.requestable_for_billing&.lrs.detect{|lr| lr&.id == to_ref}.present?
        when chargeable.is_a?(AttachedVehicleOrder)
          return to_ref if chargeable&.all_tos_part_of_avo.detect{|to| to.id == to_ref}.present?
        else
          return nil
        end
      end
    end
    return nil
  end
  def is_notes_referencing_transport_order_or_manifest?
    return false unless find_transport_order_reference.present?
    true
  end

  def display_sanitized_notes
    return notes unless is_notes_referencing_transport_order_or_manifest?
    sanitized_notes = notes.gsub("Ref#", "") 
    notes_arr = sanitized_notes.split("/") 
    notes_arr.present? && ChargeLineItem::REFERENCABLE_TRANSPORT_ORDER_TYPES.include?(notes_arr.first) ? notes_arr.first+" " + notes_arr[2] : notes
  end

  def build_content_and_charge_line(_contents, rateable_obj)
    return if _contents.blank? || rating_rule_id.blank? || !rateable_obj.is_a?(Lr) || !rating_rule.unit_is_item_uom?
    _contents = _contents.select{|lc| lc.weight.present? || lc.volumetric_weight_input.present?} if [Request::KGS, Request::TONNES].include?(rating_rule.unit) #weight we need to map only for line level weight present?
    _contents.map{|lc| content_charge_lines.build(lr_content_id: lc.id, product_category_id: lc.product_category_id) }
  end

  def is_maximum_charge?
    rating_rule.present? && rating_rule.max_charges?(total_charge.to_f)
  end

  private
  def blank_out_rating_rule_if_required
    return if new_record? || rating_rule_id.blank? || freight_charge? || !fixed
    old_value = changes['total_charge'].try(:first)
    if old_value.present? && old_value.to_f == 0.00
      self.rating_rule_id = nil if total_charge.to_f != 0.00
    end
  end

  def validate_total_charge
    byebug
     Rails.logger.info("validate_total_charge update_attributes:#{total_charge.inspect}")
     Rails.logger.info("validate_total_charge update_attributes1:#{description.inspect}")
    if ChargeHelperMethods.is_penalty?(description)
      errors.add(:total_charge, '^Total charge cannot be positive') if total_charge.to_f > 0
    else
      errors.add(:total_charge, '^Total charge cannot be negative') if total_charge.to_f < 0
    end
  end

end

# == Schema Information
#
# Table name: charge_line_items
#
#  id                  :integer          not null, primary key
#  description         :string(255)
#  applicable_tax_rate :decimal(12, 3)
#  units               :decimal(12, 3)
#  total_charge        :decimal(12, 3)
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime
#  updated_at          :datetime
#  chargeable_id       :integer
#  unit_charge         :decimal(12, 3)
#  currency            :string(20)       default("INR")
#  unit_measure        :string(10)
#  estimated_units     :decimal(12, 3)
#  chargeable_type     :string(40)
#  sequence_number     :integer
#  is_minimum_charge   :boolean          default(FALSE)
#  rating_rule_id      :integer
#  notes               :string(255)
#  is_tax_line         :boolean          default(FALSE)
#  fixed_charge        :decimal(12, 3)
#
# Indexes
#
#  by_service_provider_response_and_description  (chargeable_id,description)
#  index_response_line_items_on_response_id      (chargeable_id)
#
