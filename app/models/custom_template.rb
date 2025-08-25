class CustomTemplate < ActiveRecord::Base
  # stampable
  XSL_EXT   = 'xsl'
  XSLT_EXT  = 'xslt'
  API       = 'api'
  JSON_EXTN = 'json'
  TEMPLATE_TYPES  = [SMS, EMAIL, SHIPX_MESSAGE, SHIPX_PRINT, SHIPX_EXPORT,TERM, API, ANDROID_TEMPLATE]

  belongs_to             :company
  belongs_to             :template_master
  validates_inclusion_of :template_type, in: TEMPLATE_TYPES
  validates_presence_of  :template_name, :start_date, :end_date
  validate               :supported_template?, if: proc { |x| x.template_name.present? }
  validate               :supported_file_format?, if: proc { |x| x.custom_file_name.present? }
  validate               :validate_type_and_template, if: proc { |x| x.template_name.present? && x.template_type.present? }
  validate               :validate_template_uniqueness
  validate               :validate_custom_file_name_or_template_master_id
  validates_presence_of  :content_template_id, if: proc { |x| x.company.try(:type)!="Shipper" && x.template_type == SMS }

  CUSTOMER_INVOICE_EXPORT = 'customer_invoice_export'
  VENDOR_PAYMENT_EXPORT   = 'vendor_payment_export'
  OTP_TEMPLATES = ['otp_template', 'driver_approval_otp_template']
  RESET_PASSWORD = 'reset_password'
  EMAIL_ONLY_TEMPLATE = ["service_provider_response", RESET_PASSWORD, "quote_summary", "lr_email", "invoice_email", "email_trip_lrs", "challan_email"]

  # class methoods
  class << self
    def customizable_templates
      customizable_event_templates + 
        customizable_print_templates + 
        customizable_export_templates + 
        customizable_terms + 
        sms_only_template + email_only_template + customizable_android_templates
    end

    def template_types
      TEMPLATE_TYPES
    end 

    def template_names(template_type)
      name = case template_type
            when SMS
              CustomTemplate.customizable_event_templates + CustomTemplate.sms_only_template
            when EMAIL, SHIPX_MESSAGE
              CustomTemplate.customizable_event_templates + CustomTemplate.email_only_template
            when SHIPX_PRINT
              CustomTemplate.customizable_print_templates
            when SHIPX_EXPORT
              CustomTemplate.customizable_export_templates
            when TERM
              CustomTemplate.customizable_terms
            when ANDROID_TEMPLATE
              CustomTemplate.customizable_android_templates
            else
              []
            end
    end

    def references(company_id, template_type=nil, template_name=nil)
      return [] unless company_id.present?
      query = self.where(:company_id =>  company_id)
      query = query.where(:template_type => template_type) unless template_type.nil?
      query = query.where(:template_name => template_name) unless  template_name.nil?
      query = query.order(:reference_1)
      query.pluck(:reference_1).uniq
    end

    def print_format_names(company_id, template_type=nil, template_name=nil)
      return [] unless company_id.present?
      query = self.where(:company_id =>  company_id)
      query = query.where(:template_type => template_type) unless template_type.nil?
      query = query.where(:template_name => template_name) unless  template_name.nil?
      query = query.where('start_date <= ?', Date.current).where('end_date >= ?', Date.current)
      query = query.order(:print_format_name)
      query.pluck(:print_format_name).uniq
    end

    def customizable_event_templates
      NotificationMasterRecord.all.map do |nmr|
        EventNotificationSubscription::COMPANY_ROLE_TYPES.map do |company_role_type|
          nmr.template_base_name(company_role_type)
        end
      end.flatten.compact.sort
    end
  
    def customizable_print_templates
      ['lr_print', 'internal_lr_print', 'mobile_lr_print', 'mobile_internal_lr_print', 'internal_lr_pod_print','lr_picklist_print', 'invoice_print', 'delivery_manifest_print', 'trip_print', 'pickup_manifest_print', 'line_haul_manifest_print',
       'labels_print', 'manifest_picklist_print', 'gate_pass_print', 'pickup_loading_sheet_print', 'line_haul_loading_sheet_print', 'lrs_label_print',
       'delivery_loading_sheet_print', 'challan_print', 'payment_print', 'manifest_crossdock_print','pickup_and_delivery_manifest_print', 
       'pickup_and_delivery_loading_sheet_print', 'response_print', 'delivery_unloading_sheet_print', 'pickup_unloading_sheet_print', 'line_haul_unloading_sheet_print', 'eway_bills_details_print', 
       'delivery_unload_summary_print', 'pickup_unload_summary_print', 'line_haul_unload_summary_print', 'lr_ugc_notice_print', 'product_details_print', 'form_19_print'].sort
    end

    def customizable_terms
      ['user_acceptance']
    end
  
    def customizable_export_templates
      [CUSTOMER_INVOICE_EXPORT, VENDOR_PAYMENT_EXPORT].sort
    end
    def customizable_android_templates
      ['driver_app_label_print_template']
    end

    def sms_only_template
      OTP_TEMPLATES + [RESET_PASSWORD]
    end

    def email_only_template
      EMAIL_ONLY_TEMPLATE
    end
  end

  def self.print_templates(attrs = {})
    CustomTemplate.customizable_print_templates
  end

  private 

  def supported_file_format?
    if template_type == ANDROID_TEMPLATE 
      errors.add :file_name, "^Custom file should be an json" unless [JSON_EXTN].include?(custom_file_extension)
    else
      errors.add :file_name, "^Custom file should be an xsl" unless [XSL_EXT, XSLT_EXT].include?(custom_file_extension)
    end
  end

  def custom_file_extension
    File.extname(custom_file_name.strip)[1..-1]
  end

  def supported_template?
    unless template_type == API || CustomTemplate.customizable_templates.include?(template_name)
      errors.add :template_name, "^Customization not supported for #{template_name}"
    end
  end

  def validate_type_and_template
    valid = case template_type 
            when SMS
              (CustomTemplate.customizable_event_templates + CustomTemplate.sms_only_template).include?(template_name)
            when EMAIL, SHIPX_MESSAGE
              (CustomTemplate.customizable_event_templates + CustomTemplate.email_only_template).include?(template_name)
            when SHIPX_PRINT
              CustomTemplate.customizable_print_templates.include?(template_name)
            when SHIPX_EXPORT
              CustomTemplate.customizable_export_templates.include?(template_name)
            when TERM
              CustomTemplate.customizable_terms.include?(template_name)
            when API
              true
            when ANDROID_TEMPLATE
              CustomTemplate.customizable_android_templates.include?(template_name)
            else false
            end
    errors.add :template_name, "^Template type and name does not match" unless valid
  end

  def validate_template_uniqueness
    return errors.add :template_name, "^Date not within Range" if self.start_date.try(:to_date) >= self.end_date.try(:to_date)
    _reference_1 = self.reference_1.present? ? self.reference_1 : ["", nil]
    _print_format_name = self.print_format_name.present? ? self.print_format_name : ["", nil]
    query = CustomTemplate.where(company_id: self.company_id, template_type: self.template_type, reference_1: _reference_1, print_format_name: _print_format_name)
    query =  query.where('id != ?', self.id) if !self.id.nil?
    query = query.where(template_name: self.template_name).where("start_date <= ? AND end_date > ?", self.end_date.try(:to_date), self.start_date.try(:to_date))
    errors.add :template_name, "^Custom template already exists" if query.present?
  end

  def validate_custom_file_name_or_template_master_id
    errors.add :tempalte_name, "Either custom file name or master template must exist" unless self.custom_file_name? ^ self.template_master_id?
  end

end

# == Schema Information
#
# Table name: custom_templates
#
#  id                  :integer          not null, primary key
#  company_id          :integer
#  custom_file_name    :string(255)
#  created_at          :datetime
#  updated_at          :datetime
#  template_type       :string(50)
#  template_name       :string(256)
#  reference_1         :string(255)
#  start_date          :date
#  end_date            :date
#  template_master_id  :integer
#  content_template_id :string(255)
#
# Indexes
#
#  idx_custom_template_on_company_type_name  (company_id,template_type,template_name)
#
