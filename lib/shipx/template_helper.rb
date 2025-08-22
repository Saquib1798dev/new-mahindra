module TemplateHelper
   #load "#{Rails.root.to_s}/config/initializers/constants.rb"

  TEMPLATE_TYPES = [SMS, EMAIL, SHIPX_MESSAGE, SHIPX_PRINT, SHIPX_EXPORT, TERM, API, ANDROID_TEMPLATE]
  CUSTOMER_INVOICE_EXPORT = 'customer_invoice_export'
  VENDOR_PAYMENT_EXPORT   = 'vendor_payment_export'
  OTP_TEMPLATES = ['otp_template', 'driver_approval_otp_template']
  RESET_PASSWORD = 'reset_password'
  EMAIL_ONLY_TEMPLATE = ["service_provider_response", "invoice_email",  "lr_email", RESET_PASSWORD, "quote_summary", "email_trip_lrs", "challan_email", "email_pod_zip"]
 
  class << self
    def template_types
      TEMPLATE_TYPES
    end

    def template_names(template_type)
      name = case template_type
            when SMS
              TemplateHelper.customizable_event_templates + TemplateHelper.sms_only_template
            when EMAIL, SHIPX_MESSAGE
              TemplateHelper.customizable_event_templates + TemplateHelper.email_only_template
            when SHIPX_PRINT
              TemplateHelper.customizable_print_templates
            when SHIPX_EXPORT
              TemplateHelper.customizable_export_templates
            when TERM
              TemplateHelper.customizable_terms
            when ANDROID_TEMPLATE
              TemplateHelper.customizable_android_templates
            else
              []
            end
    end

    def validate_type_and_template(template_type, template_name)
    valid = case template_type
            when SMS
              (TemplateHelper.customizable_event_templates + TemplateHelper.sms_only_template).include?(template_name)
            when EMAIL, SHIPX_MESSAGE
              (TemplateHelper.customizable_event_templates + TemplateHelper.email_only_template).include?(template_name)
            when SHIPX_PRINT
              TemplateHelper.customizable_print_templates.include?(template_name)
            when SHIPX_EXPORT
              TemplateHelper.customizable_export_templates.include?(template_name)
            when TERM
              TemplateHelper.customizable_terms.include?(template_name)
            when API
              true
            when ANDROID_TEMPLATE
              TemplateHelper.customizable_android_templates.include?(template_name)
            else false
            end
    end

    def customizable_print_templates
      ['lr_print', 'internal_lr_print','mobile_lr_print', 'mobile_internal_lr_print', 'internal_lr_pod_print', 'lr_picklist_print', 'invoice_print', 'delivery_manifest_print', 'trip_print', 'form_19_print' 'pickup_manifest_print', 'line_haul_manifest_print',
       'labels_print', 'manifest_picklist_print', 'gate_pass_print', 'pickup_loading_sheet_print', 'line_haul_loading_sheet_print', 'lrs_label_print',
       'delivery_loading_sheet_print', 'challan_print', 'payment_print', 'manifest_crossdock_print','pickup_and_delivery_manifest_print',
       'pickup_and_delivery_loading_sheet_print', 'response_print', 'service_order_print', 'delivery_unloading_sheet_print', 'pickup_unloading_sheet_print', 'line_haul_unloading_sheet_print', 'eway_bills_details_print', 
       'delivery_unload_summary_print', 'pickup_unload_summary_print', 'line_haul_unload_summary_print', 'lr_ugc_notice_print', 'form_19_print'].sort
    end

    def template_format_names(template_name, company_ids, select_option = true)
      return [] unless template_name.present?
      CategoryCode.list_with_name_for_reference1("PrintFormatName", select_option , [company_ids].flatten.uniq.compact, template_name)
    end

    def customizable_terms
      ['user_acceptance']
    end
    def customizable_android_templates
      ['driver_app_label_print_template']
    end

    def customizable_export_templates
      [CUSTOMER_INVOICE_EXPORT, VENDOR_PAYMENT_EXPORT].sort
    end

    def sms_only_template
      OTP_TEMPLATES + [RESET_PASSWORD]
    end

    def email_only_template
      EMAIL_ONLY_TEMPLATE
    end

    def customizable_event_templates
      NotificationMasterRecord.all.map do |nmr|
        EventNotificationSubscription::COMPANY_ROLE_TYPES.map do |company_role_type|
          nmr.template_base_name(company_role_type)
        end
      end.flatten.compact.sort
    end
 
    def default_template_folder(type)
      File.join Rails.root, 'app', 'default_templates', type
    end

    def custom_template_folder(type)
      File.join Rails.root, 'app', 'custom_templates', type
    end

    def template_master_folder(type)
      File.join Rails.root, 'app', 'master_templates', type
    end

    def template(type, template_base_name, companies=[], reference=nil, template_date=Date.current, print_format = nil)
      return nil unless template_base_name.present? && type.present?
      custom_template_name(type, template_base_name, companies, reference, template_date, false, print_format) ||
        default_template_name(type, template_base_name)
    end

    def sms_template_with_content_id(template_base_name, companies=[], shipx_customer_id=nil, reference=nil, template_date=Date.current)
      type = SMS
      return nil unless template_base_name.present?
      template_name, content_id = custom_template_name(type, template_base_name, companies, reference, template_date, with_template_id = true)
      template_name, content_id = default_template_name(type, template_base_name, with_template_id=true, shipx_customer_id) unless template_name.present?
      [template_name, content_id]
    end
  
    def default_template_name(type, template_base_name, with_template_id=false, shipx_customer_id=nil)
      file_extn = type == ANDROID_TEMPLATE ? ".json" : ".xsl"
      template = filename_if_exists(default_template_folder(type), "#{template_base_name}"+"#{file_extn}")
      return template unless with_template_id
      content_id = nil
      if Rails.application.config.sms_content_template_ids.methods.include?(shipx_customer_id.to_s.to_sym)
        content_id = Rails.application.config.sms_content_template_ids.send(shipx_customer_id.to_s).try(:[], template_base_name)
      end
      notifier = SMSNotifier.notifier(Company.find_by_id(shipx_customer_id)) if content_id.blank?
      if content_id.blank? && Rails.application.config.sms_content_template_ids.methods.include?(notifier.to_s.to_sym)
        content_id = Rails.application.config.sms_content_template_ids.send(notifier.to_s).try(:[], template_base_name)
      end
      if content_id.blank? && Rails.application.config.sms_content_template_ids.methods.include?(:default)
        content_id = Rails.application.config.sms_content_template_ids.send(:default).try(:[], template_base_name)
      end
      return [template, content_id]
    end

    def filename_if_exists(folder_name, base_name)
      file_name = File.join folder_name, base_name
      exists =  File.exists?(file_name) if file_name.present?
      exists ? file_name : Rails.logger.info("template not found for -- #{file_name}") && nil
    end

    def custom_template_name(type, template_base_name, companies=[], reference=nil, template_date=Date.current, with_template_id=false, print_format = nil)
      return nil unless type.present? && template_base_name.present? && companies.present?
      query = CustomTemplate.where(template_type: type).
                where(template_name: template_base_name).
                where(company_id: companies).
                where("? Between start_date and end_date", template_date)
      if print_format.present?
       query = query.where(print_format_name: [print_format, nil, ''])
      else
       query = query.where(print_format_name: [nil, ''])
      end
      query = query.where(reference_1: [nil, reference, '']) if reference.present?
      if with_template_id
        template_name, content_id = best_match_template(type, query.all, companies, reference, with_template_id=true, print_format)
        return [template_name, content_id]
      else
        return best_match_template(type, query.all, companies, reference, nil, print_format)
      end
    end

    def best_match_template(type, templates, companies, reference, with_template_id=false, print_format = nil)
      return nil unless templates.present?
      if templates.size > 1
        templates = templates.sort_by { |tmpl| companies.index(tmpl.company_id) || 999999 }
        templates = templates.select { |tmpl| tmpl.company_id == templates.first.company_id }.sort_by { |tmpl| tmpl.reference_1.to_s }
      end
      templates = print_format.present? && templates.select { |tmpl| tmpl.print_format_name == print_format }.presence || templates
      templates = reference.present? && templates.select { |tmpl| tmpl.reference_1 == reference }.presence || templates
      _tmpl = templates.first
      if !_tmpl.try(:custom_file_name).blank?
        res = filename_if_exists(custom_template_folder(type), _tmpl.try(:custom_file_name))
      elsif !_tmpl.try(:template_master_id).blank?
        res = filename_if_exists(template_master_folder(type), TemplateMaster.find(_tmpl.template_master_id).try(:file_name))
      else
        res = false
      end 
      return with_template_id ? [res, _tmpl&.content_template_id] : res
    end
  end
end
