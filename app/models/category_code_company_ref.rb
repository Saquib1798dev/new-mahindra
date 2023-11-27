class CategoryCodeCompanyRef < ActiveRecord::Base
  serialize :data, Hash

  belongs_to :company
  belongs_to :category_code

  validate  :validations
  before_save :merge_existing_data


  private
  def merge_existing_data
    if data_changed?
      _existing_data = data_was || {}
      self.data = _existing_data.merge(data)
    end
  end

  def validations
    if data_changed?
     config = category_code.company_ref_config(company_id)
      data.each do |k,v|
        if !config.keys.include?(k)
          errors.add(:base, "Invalid reference: #{k}")
        end
        if v.present? && config.keys.include?(k)
          case config[k]["ref_type"]
          when AdditionalRefConfig::SUPPORTED_TYPE_SELECT
            cat_codes = CategoryCode.code_objects_for(config[k]["select_ref_category_code"], company_id).map(&:name)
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
            errors.add(:base, "Numeric value must be greater than or equal to 1.") unless v.to_i > 0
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
# Table name: category_code_company_refs
#
#  id               :integer          not null, primary key
#  category_code_id :integer
#  company_id       :integer
#  data             :text(16777215)
#  creator_id       :integer
#  updater_id       :integer
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
# Indexes
#
#  idx_company_category_code_id  (company_id,category_code_id)
#
