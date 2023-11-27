module DashboardHelper
  include Rack::Utils
  def shipper_alert_message
    if shipper?
      dashboard_quotes  = current_user.dashboard_quotes('1') # for now, lets fetch first page. Ideally should do a count
      number_of_quotes  = dashboard_quotes.size
      number_of_replies = dashboard_quotes.inject(0) { |replies, quote| replies +
                                                       quote.quote_service_provider_responses.count(:conditions => "status = 'responded'") }
      quotes = pluralize(number_of_quotes, "consignment")
      replies = pluralize(number_of_replies, "reply")
      if number_of_quotes > 0
       "<p class=\"alert\">You have #{replies} for #{quotes}.</p>".html_safe #Safe
       end
    end
  end

  def service_provider_alert_message
    if service_provider?
      # dashboard_quotes, rejected_quotes, responses = current_user.employed_by.service_provider_dashboard_quotes
      # for now, lets fetch first page. Ideally should do a count
      dashboard_quotes, rejected_quotes, responses = current_user.service_provider_dashboard_quotes('1')
      if responses && responses.size > 0
        number_of_quotes_awaiting_response = responses.select{ |response| response.initialized? &&
                                                                !(response.quote.is_booked? || response.quote.is_closed_or_canceled?) }.size
        if number_of_quotes_awaiting_response > 0
          str = pluralize(number_of_quotes_awaiting_response, "new quote")
          "<p class=\"alert\">You have ".html_safe + "#{str}" + " waiting for your response.</p>".html_safe #Safe
        end
      end
    end
  end

  def feedback_user_name
    current_user.present? ? current_user.name : ""
  end

  def feedback_user_email
    current_user.present? ? current_user.email : ""
  end

  def saved_search_link(saved_search)
    if saved_search.present?
      if saved_search.referer == 'consignments#index' || saved_search.referer == 'consignments#deliveries'
        search_consignments_path(:q => saved_search.query, :referer => saved_search.referer)
      elsif saved_search.referer == 'quotes#index'
        search_quotes_path(:q => saved_search.query, :referer => saved_search.referer)
      elsif saved_search.referer == 'quotes#bookings'
        bookings_search_quotes_path(:q => saved_search.query, :referer => saved_search.referer)
      elsif saved_search.referer == 'messages#inbox'
        inbox_search_messages_path(:q => saved_search.query, :referer => saved_search.referer)
      elsif saved_search.referer == 'messages#outbox'
        outbox_search_messages_path(:q => saved_search.query, :referer => saved_search.referer)
      elsif saved_search.model_name == 'Payment'
        tab = parse_nested_query(saved_search.referer.split('#')[1].split('?')[1])['tab']
        dashboard_payments_path(:q => saved_search.query, :tab => tab)
      elsif saved_search.referer == "manifests#challans"
        challan_search_manifests_path(:q => saved_search.query, :referer => saved_search.referer)
      else
        if saved_search.referer.present?
          c, a = saved_search.referer.split('#')
          url_for(:controller => c, :action => 'search', :q => saved_search.query, :referer => saved_search.referer)
        end
      end
    end
  end

  def lastmile_apk_exists?
    file_name = File.join apk_folder, lastmile_apk_file_name
    file_name.present? && File.exists?(file_name) 
  end

  def lastmile_apk_url
    apk_url + lastmile_apk_file_name
  end

  def lastmile_apk_file_name
    'LastmileDelivery.apk'
  end

  def lastmile_apk_image
    'm_lastmile.png'
  end

  def caa_apk_exists?
    file_name = File.join apk_folder, caa_apk_file_name
    file_name.present? && File.exists?(file_name)
  end

  def caa_apk_url
    apk_url + caa_apk_file_name
  end

  def caa_apk_file_name
    'ConsigneeAppointmentApp.apk'
  end

  def custom_lastmile_apk_image_exists?
    file_name = File.join(theme_folder(current_company), lastmile_apk_image) if theme_folder(current_company).present?
    file_name.present? && File.exists?(file_name)
  end

  def custom_lastmile_apk_image
    "#{theme_url(current_company)}/#{lastmile_apk_image}"
  end

  def lastmile_apk_image_tag
    image = custom_lastmile_apk_image_exists? ? custom_lastmile_apk_image : lastmile_apk_image
    image_tag(image, :alt => 'Consignment Tracking', :title => 'Download consignment lastmile app', :class => 'tipsy_tag')
  end
end
