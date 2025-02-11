class NumericRange < ActiveRecord::Base
  RANGE_TYPE_LR                = 'Lr'
  RANGE_TYPE_INVOICE_REFERENCE = 'InvoiceRef'
  RANGE_TYPE_MANIFEST          = 'Manifest'
  RANGE_TYPE_CUSTOMER_CODE     = 'CustomerCode'
  RANGE_TYPE_VENDOR_CODE       = 'VendorCode'
  RANGE_TYPE_VENDOR_NOTE      = 'VendorNotes'
  RANGE_TYPE_CUSTOMER_NOTE      = 'CustomerNotes'
  RANGE_TYPE_VENDOR_INVOICE_REFERENCE = 'VendrInvoiceRef'
  RANGE_TYPE_SEAL              = 'Seal'
  RANGE_TYPE_CUSTOM            = 'Custom'
  RANGE_TYPE_PICKUP_REQUEST    = 'PickupRequest'
  RANGE_TYPES = [RANGE_TYPE_LR, RANGE_TYPE_INVOICE_REFERENCE, RANGE_TYPE_MANIFEST,RANGE_TYPE_CUSTOMER_CODE,RANGE_TYPE_VENDOR_CODE,RANGE_TYPE_VENDOR_INVOICE_REFERENCE, RANGE_TYPE_SEAL, RANGE_TYPE_CUSTOM, RANGE_TYPE_PICKUP_REQUEST, RANGE_TYPE_CUSTOMER_NOTE, RANGE_TYPE_VENDOR_NOTE]

  audited  :allow_mass_assignment => true

  belongs_to :provided_service

  belongs_to :facility
  belongs_to :company
  belongs_to :customer, :class_name => 'Company'

  before_validation           :set_auto_generate
  validates_presence_of       :company_id, :range_type
  validates_presence_of       :facility_id, :if => :facility_level_range

  validates_numericality_of   :range_1_start,   :greater_than_or_equal_to => 0, :allow_nil => true
  validates_numericality_of   :range_1_end,     :greater_than_or_equal_to => 0, :allow_nil => true
  validates_numericality_of   :range_1_current, :greater_than_or_equal_to => 0, :allow_nil => true
  validates_numericality_of   :range_2_start,   :greater_than_or_equal_to => 0, :allow_nil => true
  validates_numericality_of   :range_2_end,     :greater_than_or_equal_to => 0, :allow_nil => true
  validates_numericality_of   :range_2_current, :greater_than_or_equal_to => 0, :allow_nil => true

  validate                    :set_defaults_and_validate_ranges
  validates_inclusion_of      :range_type, :in => RANGE_TYPES
  validates_uniqueness_of     :company_id, :scope => [:facility_id, :range_type, :provided_service_id, :auto_generate, :priority, :customer_id, :consignment_type],
                              :message => '^Range already exists for service provider at this facility', if: Proc.new { |av| av.auto_generate }
  validate                    :validate_check_digit_algo

  scope  :by_company, lambda { |c| where(company_id: c) }
  scope  :by_facility, lambda { |f| where(facility_id: f) }
  scope :for_generation, -> { where(auto_generate: true) }
  scope  :for_validation,  -> { where(auto_generate: false) }

  attr_accessor :validation_only
  
  def self.next(record)
    _hash = NumericRange.next_with_range(record, count=1)
    _hash.present? ? _hash[:numbers]&.first : nil
  end

  def self.next_with_range(record, count=1)
    return {} unless record && (record.is_a?(NumericRange) || record.is_a?(Array))
    range_id, numbers = nil, nil
    if record.is_a?(Array)
      record.each do |range|
        _hash = NumericRange.next_with_range(range, count)
        range_id, numbers = _hash[:range_id], _hash[:numbers]
        break if numbers.present?
      end
    else
      begin
        range_id, numbers = record.id, record.next(count)
      rescue ActiveRecord::StaleObjectError
        range_id, numbers = record.id, record.reload.try(:next, count)
      end
    end

    numbers.present? ? { numbers: numbers, range_id: range_id } : {}
  end

  def self.check_digit_algo_list
    CategoryCode.codes_for(CHECK_DIGIT_ALGO).map{|e| [e, e]}.unshift(["None", nil])
  end

  def validate_number(number)
    validate_against_range(range_prefix_1, range_suffix_1, range_1, number,range_1_length) || validate_against_range(range_prefix_2, range_suffix_2, range_2, number,range_2_length)
  end

  def validate_against_range(range_prefix, range_suffix, range, number,range_length)
    number_s = number.to_s.dup
    prefix_length = range_prefix.to_s.length
    suffix_length = range_suffix.to_s.length

    if check_digit_algo.present?
      return false unless CheckDigitHelper.valid?(number_s, check_digit_algo, company_id, facility_id, reference)
      number_s = number_s[0..-2]
    end

    return false if number_s.length < (prefix_length + suffix_length)

    prefix = (number_s.slice!(0..(prefix_length-1)) if prefix_length > 0) || ""
    suffix = (number_s.slice!((number_s.length-suffix_length)..-1) if suffix_length > 0) || ""
    number = (number_s =~ /^[\d]+$/) ?  number_s.to_i : nil
    return false if (prefix != range_prefix.to_s) || (suffix != range_suffix.to_s) || !(range.include?(number) && number_s.length == range_length)
    return true
  end


  def next(count=1)    
    ret_numbers = []
    numbers_by_range = {}
    NumericRange.transaction do  
      remaining = count
      ["range_1", "range_2"].each do |range_x|
        break unless remaining > 0

        numbers_from_range = get_next_numbers_from(range_x, remaining)
        next unless numbers_from_range.present?

        send(range_x + "_current=", numbers_from_range.last)
        self.without_auditing{save!}

        numbers_by_range[range_x] = numbers_from_range
        remaining -= numbers_from_range.length
      end

      return [] unless numbers_by_range.present?
      numbers_by_range.each do |range_x, numbers_from_range|
        numbers_from_range.each do |no|
          number = case range_x
                   when "range_1" then [range_prefix_1, "%0#{range_1_length}d" % no, range_suffix_1].join
                   when "range_2" then [range_prefix_2, "%0#{range_2_length}d" % no, range_suffix_2].join
                   end
          number = add_check_digit(number)
          ret_numbers << number
        end
      end
    end
    ret_numbers
  end

  def range_1_start_number
    display_number_for(range_1_start,'1')
  end

  def range_1_current_number
    display_number_for(range_1_current,'1')
  end

  def range_1_end_number
    display_number_for(range_1_end,'1')
  end

  def range_2_start_number
    display_number_for(range_2_start,'2')
  end

  def range_2_current_number
    display_number_for(range_2_current,'2')
  end

  def range_2_end_number
    display_number_for(range_2_end,'2')
  end

  def display_number_for(number=nil,range_number)
      return nil unless number
      if range_number == "1" && range_1.include?(number)
        number = [range_prefix_1, "%0#{send(:range_1_length)}d" % number, range_suffix_1].join
      elsif range_number == "2" && range_2.include?(number)
        number = [range_prefix_2, "%0#{send(:range_2_length)}d" % number, range_suffix_2].join
      else
         number = nil
       end
      number = add_check_digit(number)
    number
  end

  def add_check_digit(number)
    return number unless number.present? && check_digit_algo.present?
    check_digit = CheckDigitHelper.generate(number, check_digit_algo, company_id, facility_id, reference)
    (check_digit.present? && check_digit.size == 1) ? number + check_digit : number
  end

  def company_name
    company.try(:name)
  end

  def reset_current!
    NumericRange.transaction do
      self.range_1_current = range_1_start if range_1_start.present?
      self.range_2_current = range_2_start if range_2_start.present?
      save!
    end
  end

  def self.system_lr_number
    system_ranges = Transtech.first.lr_ranges_for(:generation)
    NumericRange.next(system_ranges)
  end

  def lr_range_provided_service_name
    _name = provided_service.try(:name)
    _name += " (#{provided_service.try(:service_opts)})" if provided_service.try(:service_opts).present?
    _name
  end

  def pr_range_provided_service_name
    _name = provided_service.try(:name)
    _name += " (#{provided_service.try(:service_opts)})" if provided_service.try(:service_opts).present?
    _name
  end

  def inherited_by_comapny_ids
    [self.company_id,Company.where(lr_range_inherit_from_company_id: self.company_id).map(&:id)].flatten.compact
  end

  def generate_lr_number_utilization_report_csv(current_company,attrs)
    emails = attrs[:emails]
    range_1_length = send('range_1' + "_length")
    range_2_length = send('range_2' + "_length")
    start_val = attrs[:range_start].to_i
    end_val = attrs[:range_end].to_i
    range_1_list = (start_val..end_val).to_a.flatten.compact.map { |num| [range_prefix_1, "%0#{range_1_length}d" % num, range_suffix_1].join} if (range_1_start.present? && range_1_end.present? && range_1_start <= start_val && range_1_end >= end_val) && attrs[:range] != "Range2"
    range_2_list = (start_val..end_val).to_a.flatten.compact.map { |num| [range_prefix_2, "%0#{range_2_length}d" % num, range_suffix_2].join }.flatten.compact if (range_2_start.present? && range_2_end.present? && range_2_start <= start_val && range_2_end >= end_val) && attrs[:range] == "Range2"
    all_numbers = range_1_list.to_a + range_2_list.to_a
    record_array =CSV.generate do |csv|
      csv << ["LR#","Shipper","Original Shipper","Status","Consignor City/State","Consignee City/State","Service","Vehicle Category"]
      relations_to_preload = [:provided_service_option, :truck_category]
      all_numbers.each_slice(400) do |batch|

        consignments = _consignments = Lr.where(service_provider_id: inherited_by_comapny_ids ,number: batch)
        consignments = consignments.where(shipper_id: current_company.id) if current_company != company
        consignments = consignments.preload(relations_to_preload).all

        batch.each do |number|
          _consignments = consignments.select { |lr| lr.number == number }
          _consignments.map { |lr|  csv << [lr.number,lr.shipper.try(:name),lr.original_shipper.try(:name),lr.status,"#{lr.consignor_city}/#{lr.consignor_state}","#{lr.consignee_city}/#{lr.consignee_state}",lr.provided_service_option.try(:name),lr.truck_category.try(:name)] }
          csv << [number, "Not Used","","","","","",""] if _consignments.blank?
        end
      end
    end
      header_size = record_array.match(/^[^\n]*\n/).try(:[], 0).try(:size).to_i
      report_in_kb = record_array.bytesize / 1024
      file_name = 'lr_utilization_report'
      if header_size < 990 && report_in_kb <= Rails.application.config.shipx_report_zip_threshold_kb
        attrs = {file_name+ '.csv' => [record_array]}
      else
        attrs ={file_name + '.zip' => ReportRecord.zip_report(file_name.underscorize, CSV_FORMAT, record_array)}
      end
    NotificationMailer.mail_with_attachments(self, emails.try(:split, ',').try(:flatten).presence, "LR Utilization Report", "PFA", attrs).deliver
  end
  
  #This can be handled when requirement comes
  # def generate_seal_number_utilization_report_csv(current_company,attrs)
  #   emails = attrs[:emails]
  #   range_1_length = send('range_1' + "_length")
  #   range_2_length = send('range_2' + "_length")
  #   start_val = attrs[:range_start].to_i
  #   end_val = attrs[:range_end].to_i
  #   range_1_list = (start_val..end_val).to_a.flatten.compact.map { |num| [range_prefix_1, "%0#{range_1_length}d" % num, range_suffix_1].join} if (range_1_start.present? && range_1_end.present? && range_1_start <= start_val && range_1_end >= end_val) && attrs[:range] != "Range2"
  #   range_2_list = (start_val..end_val).to_a.flatten.compact.map { |num| [range_prefix_2, "%0#{range_2_length}d" % num, range_suffix_2].join }.flatten.compact if (range_2_start.present? && range_2_end.present? && range_2_start <= start_val && range_2_end >= end_val) && attrs[:range] == "Range2"
  #   all_numbers = range_1_list.to_a + range_2_list.to_a
  #   record_array =CSV.generate do |csv|
  #     csv << ["Seal#","Trip#","Lane Name","Service","Vehicle Category"]
  #     manifests = Manifest.where(service_provider_id: inherited_by_comapny_ids)

  #     all_numbers.each_slice(400) do |batch|
  #       batch.each do |number|
  #         _manifests = manifests.select{ |manifest| manifest.challan.try(:seal_number).try(:include?, number)}
  #         _manifests.map{ |manifest| csv << [number, manifest.number, manifest.lane.try(:name), manifest.challan.try(:service).try(:name), manifest.challan.try(:truck_category).try(:name)]}
  #         csv << [number, "Not Used","","","","",""]  if _manifests.blank?
  #       end
  #     end
  #   end
  #   header_size = record_array.match(/^[^\n]*\n/).try(:[], 0).try(:size).to_i
  #   report_in_kb = record_array.bytesize / 1024
  #   file_name = 'seal_utilization_report'
  #   if header_size < 990 && report_in_kb <= Rails.application.config.shipx_report_zip_threshold_kb
  #     attrs = {file_name+ '.csv' => [record_array]}
  #   else
  #     attrs ={file_name + '.zip' => ReportRecord.zip_report(file_name.underscorize, CSV_FORMAT, record_array)}
  #   end
  #   NotificationMailer.mail_with_attachments(self, emails.try(:split, ',').try(:flatten).presence, "Seal Utilization Report", "PFA", attrs).deliver
  # end

  

  private

  def set_auto_generate
    unless validation_only.nil?
      self.auto_generate = [true, "true"].include?(validation_only) ? false : true
    end
    true
  end

  def validate_check_digit_algo
    errors.add(:base, "Invalid Check Digit Algorithm") if check_digit_algo.present? && !CategoryCode.codes_for(CHECK_DIGIT_ALGO).include?(check_digit_algo)
  end

  def set_defaults_and_validate_ranges
    if range_1_end.blank? && self.range_2_end.blank?
      errors.add(:base, "Values for at least one of the ranges should be entered")
    else
      self.range_1_start = 0 if range_1_end.present? && range_1_start.blank?
      self.range_2_start = 0 if range_2_end.present? && range_2_start.blank?

      if range_length
        errors.add(:base, "Range value cannot be more than 20 digits.")
      end
  
      if range_1_start.present? && range_1_end.present? && range_1_end < range_1_start
        errors.add(:base, "End value should be greater than start value for range 1")
      end

      if range_2_start.present? && range_2_end.present? && range_2_end < range_2_start
        errors.add(:base, "End value should be greater than start value for range 2")
      end
  
      if range_1_current.present? && !range_1.include?(range_1_current)
        errors.add(:base, "Current value should be within the start and end for range 1")
      end

      if range_2_current.present? && !range_2.include?(range_2_current)
        errors.add(:base, "Current value should be within the start and end for range 2")
      end
    end
  end

  def range_length
    (range_1_start.present? && range_1_start.to_s.length > 20) || (range_1_end.present? && range_1_end.to_s.length > 20) ||
    (range_2_end.present? && range_2_end.to_s.length > 20) || (range_2_end.present? && range_2_end.to_s.length > 20)
  end

  def range_1_length
    range_1_end.present? ? range_1_end.to_s.length : 0
  end

  def range_2_length
    range_2_end.present? ? range_2_end.to_s.length : 0
  end

  def range_1
    range_1_end.present? ? (range_1_start.to_i..range_1_end.to_i) : (0...0)
  end

  def range_2
    range_2_end.present? ? (range_2_start.to_i..range_2_end.to_i) : (0...0)
  end

  def get_next_numbers_from(range_x, count=1)
    range = send(range_x)
    return nil if range.first > range.last || range.last <= 0
    current = send(range_x + "_current")

    numbers = []
    if current.blank? || current == 0
      numbers = range.first(count)
    elsif range.include?(current)
      while (numbers.size < count && current < range.last)
        current = current + 1
        numbers << current
      end
    end
    numbers
  end

  

  def facility_level_range
    false #range_type && [RANGE_TYPE_MANIFEST].include?(range_type)
  end
  
end

# == Schema Information
#
# Table name: numeric_ranges
#
#  id                  :integer          not null, primary key
#  range_type          :string(15)
#  company_id          :integer
#  facility_id         :integer
#  range_prefix_1      :string(15)
#  range_suffix_1      :string(15)
#  range_1_start       :integer
#  range_1_end         :integer
#  range_1_current     :integer
#  range_2_start       :integer
#  range_2_end         :integer
#  range_2_current     :integer
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime
#  updated_at          :datetime
#  lock_version        :integer          default(0)
#  auto_generate       :boolean          default(TRUE)
#  provided_service_id :integer
#  range_prefix_2      :string(15)
#  range_suffix_2      :string(15)
#  check_digit_algo    :string(50)
#  priority            :integer          default(10)
#  is_disabled         :boolean          default(FALSE)
#  customer_id         :integer
#  reference           :string(255)
#  consignment_type    :string(255)
#
# Indexes
#
#  index_numeric_ranges_on_company_id_and_range_type  (company_id,range_type)
#
