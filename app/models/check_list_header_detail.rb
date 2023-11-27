class CheckListHeaderDetail < ActiveRecord::Base
  RESPONSE_TYPE = ["Yes/No","Text","Number","Ok"]

  after_initialize :default_values
  before_validation :sanitize_values
  validates_presence_of :question
  validates_uniqueness_of :question,case_sensitive: false, scope: [:response_type,:check_list_header_id], :message => "^Question is already taken"
  validate :validate_acceptable_value
  validate :check_type_option
  validate :default_check_type_option
  #attr_accessible :check_list_header_id, :question, :response_type, :status

  belongs_to :check_list_header
  has_many :check_list_response_details  

 def cl_response_detail(cl_response_header)
    _cl_response_detail = check_list_response_details.where(check_list_response_header_id: cl_response_header.try(:id)).last
    _cl_response_detail.response if _cl_response_detail.present?
  end

  private

  def validate_acceptable_value
    return if acceptable_values.blank?
    acceptable_values_array = convert_to_array(acceptable_values)
    type_option_array = convert_to_array(type_option)
    errors.add(:acceptable_values, "should be eligible options") if (acceptable_values_array - type_option_array).present?
  end

  def default_values
    self.status ||= "Active"
  end

  #Ex:- if user send this"this ,  that". will save as "this,that"
  def sanitize_values
    self.type_option = sanitize_options(type_option) if type_option_changed?
    self.acceptable_values = sanitize_options(acceptable_values) if acceptable_values_changed?
  end

  def sanitize_options(options)
    convert_to_array(options).join(",")
  end

  def convert_to_array(options)
    options.to_s.split(",").compact.map(&:strip).reject(&:blank?)
  end

  def check_type_option
    if response_type == "Radio" && type_option.strip == ""
      errors.add(:type_option, "cannot be blank")
    end 
  end

  def default_check_type_option
    if response_type == "Number" && default_type_option.present? && !default_type_option.match(/^[0-9]+$/)
      errors.add(:default_type_option, "Should be Numeric")
    end 
  end

end

# == Schema Information
#
# Table name: check_list_header_details
#
#  id                   :integer          not null, primary key
#  check_list_header_id :integer          not null
#  question             :string(255)
#  response_type        :string(255)
#  status               :string(255)
#  created_at           :datetime
#  updated_at           :datetime
#  type_option          :string(255)
#  default_type_option  :string(255)
#  acceptable_values    :string(255)
#
