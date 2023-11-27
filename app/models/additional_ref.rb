class AdditionalRef < ActiveRecord::Base
  serialize :data, Hash

  belongs_to :additional_referenceable, polymorphic: true, inverse_of: :additional_ref
  validate  :validations
  before_save :merge_existing_data
  before_save :trigger_related_analytics_jobs
  after_save :call_extension_on_save
  before_save :call_modified_event
  attr_accessor :current_user_id

  def trigger_related_analytics_jobs
    case additional_referenceable_type
    when 'ConsignmentInvoice'
      additional_referenceable.trigger_analytics_job
    when 'TransportOrder'
      [:trigger_analytics_job_for_analytics_lr,
      :trigger_analytics_job_for_analytics_invoice_detail,
      :trigger_analytics_job_for_analytics_challan].each do |_method|
        additional_referenceable.send(_method) if additional_referenceable.respond_to?(_method)
      end
    when 'Invoice'
      additional_referenceable.trigger_analytics_job_for_analytics_invoice
    end
  end

  def call_modified_event
    return true unless changes.present? && additional_referenceable.respond_to?(:create_additional_ref_modified_event!)
    return true unless current_user_id.present?
    current_user = User.find_by_id(current_user_id)
    _changes = Hash.new
    changes["data"].to_a.flat_map(&:entries).group_by(&:first).map{|k,v| _changes[k] = v.map(&:last).count == 1 ? ['', v.map(&:last).last] :  v.map(&:last) }
    desc = _changes.map{|l, v| "#{l} changed from #{v.map{|z| z.blank? ? "' '" : z}.join(' to ')}" if v.uniq.count > 1}.flatten.compact.join(', ')
    desc = "Additional References Changed : " + desc if desc.present? && !additional_referenceable.is_a?(ConsignmentInvoice) || !additional_referenceable.is_a?(LrContent)
    additional_referenceable.create_additional_ref_modified_event!(current_user, desc) if desc.present?
    true
  end

  def participants
    additional_referenceable.respond_to?(:participants) &&
      additional_referenceable.participants ||
      []
  end

  def call_extension_on_save
    ExtensionManager.call_extension(:additonal_ref_after_save, participants, additonal_ref: self, additional_referenceable: additional_referenceable)
  end

  private

  def merge_existing_data
    if data_changed?
      _existing_data = data_was || {}
      self.data = _existing_data.merge(data)
    end
  end

  def validations
    if data_changed?
     config = additional_referenceable.additional_ref_config
      data.each do |k,v|
        if !config.keys.include?(k)
          errors.add(:base, "Invalid reference: #{k}")
        end
        if v.present? && config.keys.include?(k) 
          case config[k]["ref_type"]
          when AdditionalRefConfig::SUPPORTED_TYPE_SELECT
            cat_codes = CategoryCode.code_objects_for(config[k]["select_ref_category_code"], additional_referenceable.shipx_customer).map(&:name)
            if cat_codes.map(&:downcase).include?(v&.downcase)
              data[k] = cat_codes.select{|c| c.downcase == v.downcase}.first
            else
              errors.add(:base, "Value for '#{k}' should be CategoryCode")
            end
          when AdditionalRefConfig::SUPPORTED_TYPE_DATE
            if v.is_date?
              v = v.strip.gsub(/[+-][0]+:[0]+[:0]*$/, '')
              data[k] = Request.formatted_date2(Time.zone.parse(v), v.size > 11)
            else
              errors.add(:base, "Value for '#{k}' should be Date") if v.present?
            end
          when AdditionalRefConfig::SUPPORTED_TYPE_NUMERIC
            errors.add(:base, "Value for '#{k}' should be numeric") unless v.is_numeric?
            #errors.add(:base, "Numeric value must be greater than or equal to 1.") unless v.to_i > 0
          else
            next
          end
        end
      end
    end
  end
end

# == Schema Information
#
# Table name: additional_refs
#
#  id                            :integer          not null, primary key
#  additional_referenceable_id   :integer
#  additional_referenceable_type :string(255)
#  data                          :text(16777215)
#  creator_id                    :integer
#  updater_id                    :integer
#  created_at                    :datetime         not null
#  updated_at                    :datetime         not null
#
# Indexes
#
#  idx_referenceable_id_type  (additional_referenceable_type,additional_referenceable_id)
#
