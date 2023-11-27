class EmailNotifier < ActionMailer::Base
#  NotificationMasterRecord.all.each do |nmr|
#    underscorized_name = nmr.underscorized_name
#    ['service_provider', 'shipper'].each do |company_role_type|
#      method_name = "#{company_role_type}_#{underscorized_name}"
#      define_method method_name do|event, notification_master_record, eventable, emails| # def shipper_request_created(event, notification_master_record, eventable, emails)
#        @event = event
#        @eventable = eventable
#        @notification_master_record = notification_master_record 
#        mail(:subject => "#{eventable.email_prefix} #{nmr.subject_line(eventable, company_role_type)}",
#             :to => emails,
#             :from => eventable.email_notification_sender_id(event, company_role_type))
#        #subject     "#{eventable.email_prefix} #{nmr.subject_line(eventable, company_role_type)}"                                        #   subject    "[shipX.in] New Request# R501"
#        #recipients  emails                                                                                                #   recipients emails
#        #from        eventable.email_notification_sender_id(event, company_role_type)                                   #   from       "operations@shipx.in"
#        #body        :event => event, :eventable => eventable, :notification_master_record => notification_master_record   #   body       :event => event, :eventable => eventable, :notification_master_record => notification_master_record
#        #template   eventable.template(method_name)
#      end                                                                                                                 # end
#    end
#  end

  def deliver_email(event, company_role_type, email_ids)
    @content = event.email_content(company_role_type)
    if @content.present? 
      content_type = TranstechHelper.is_html?(@content) ? 'text/html' : 'text/plain'
      mail(subject: event.email_subject(company_role_type),
           to: email_ids,
           from: TranstechHelper.email_sender_id(event.eventable),
           content_type: content_type,
           template_path: 'common_partials',
           template_name: 'xslt')

    end
  end
end
