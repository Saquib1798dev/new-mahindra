module RfpHeadersHelper
  def display_responses_count(rfp_header, opts={})
    service_provider_id = opts[:service_provider]
    proposal_request = rfp_header.proposal_requests.find(opts[:lane]) if opts[:lane].present?
    responded, sent = if proposal_request.present? && service_provider_id.present?
                        [proposal_request.
                         responses.
                         where(service_provider_id: service_provider_id).
                         where(status: Response::RESPONDED).
                         count,
                         proposal_request.
                         responses.
                         where(service_provider_id: service_provider_id).
                         where(status: [Response::INITIALIZED, Response::UNDER_REVIEW, Response::RESPONDED]).
                         count]
                     elsif proposal_request.present?
                        [proposal_request.
                         responses.
                         where(status: Response::RESPONDED).
                         count,
                         proposal_request.
                         responses.
                         where(status: [Response::INITIALIZED, Response::UNDER_REVIEW, Response::RESPONDED]).
                         count]
                     elsif service_provider_id.present?
                        [rfp_header.
                         proposal_responses.
                         where(service_provider_id: service_provider_id).
                         where(status: Response::RESPONDED).
                         count,
                         rfp_header.
                         proposal_responses.
                         where(service_provider_id: service_provider_id).
                         where(status: [Response::INITIALIZED, Response::UNDER_REVIEW, Response::RESPONDED]).
                         count]
                     else
                        [rfp_header.
                         proposal_responses.
                         where(status: Response::RESPONDED).
                         count,
                         rfp_header.
                         proposal_responses.
                         where(status: [Response::INITIALIZED, Response::UNDER_REVIEW, Response::RESPONDED]).
                         count]
                     end
    "#{responded}/#{sent}"
  end

  def display_accepted_responses_count(rfp_header)
    accepted, responded = [rfp_header.
                           proposal_responses.
                           where(status: Response::RESPONDED).
                           where(is_booked: true).
                           count,
                           rfp_header.
                           proposal_responses.
                           where(status: Response::RESPONDED).
                           count]
    "#{accepted}/#{responded}"
  end

  def send_reminders_rfp_header_link(rfp_header)
    facebox_link_to image_tag('i/Icon-Email.png', alt: 'Reminder', title: 'Reminder service providers about this RFP', class: 'tipsy_tag'), url: email_reminders_form_rfp_header_path(rfp_header), method: :get
  end

  def close_rfp_header_link(rfp_header, content=nil, options={})
    base_options = {method: :put}
    if rfp_header.
        proposal_responses.
        where("responses.status = ? AND responses.is_booked = ?",
              Response::RESPONDED,
              false).count.nonzero?
     base_options[:'data-confirm'] = "There are unaccepted responses. Are you sure you want to close?"
    end
    content ||= image_tag('check.png', alt: 'Close', title: 'Close this RFP', class: 'tipsy_tag')
    link_to(content,
            close_rfp_header_path(rfp_header),
            base_options.merge(options))
  end

  def delete_rfp_header_link(rfp_header)
    link_to(rfp_header_path(rfp_header), method: :delete, data:{confirm: "Delete this RFP?"}) do
      image_tag('i/Icon-Delete.png', alt: 'Cancel', title: 'Cancel this RFP', class: 'tipsy_tag')
    end if rfp_header.proposal_responses.where(status: Response::RESPONDED).count.zero?
  end

  def edit_rfp_header_link(rfp_header)
    link_to(edit_rfp_header_path(rfp_header)) do
      image_tag('edit_small.png', alt: 'Edit', title: 'Edit this RFP', class: 'tipsy_tag')
    end
  end

  def delete_rfp_lane_link(lane)
    link_to(proposal_request_path(lane), method: :delete, data:{confirm: "Delete this Lane?"}) do
      image_tag('i/Icon-Delete.png', alt: 'Delete', title: 'Delete this Lane', class: 'tipsy_tag')
    end if lane.proposal_responses.where(status: Response::RESPONDED).count.zero?
  end

  def send_requests_rfp_lane_link(lane)
    link_to(send_requests_proposal_request_path(lane), method: :put) do
      image_tag('arrow-right.png', alt: 'Send', title: 'Send requests to all service providers for this lane', class: 'tipsy_tag')
    end if lane.responses.where("responses.status" => Response::UNDER_REVIEW).count.nonzero?
  end

  def rfp_service_provider_declined?(lane)
    responses = lane.responses.where(service_provider_id: current_user.employed_by_id)
    responses.count.eql?(1) and responses.first.status.eql?(Response::DECLINED)
  end

  def rfp_service_provider_decline_link(lane)
    responses = lane.responses.where(service_provider_id: current_user.employed_by_id)
    link_to(decline_proposal_request_response_path(lane, responses.first), method: :put) do
      image_tag('refuse-request.png', alt: 'Decline', title: 'Decline this request', class: 'tipsy_tag')
    end if responses.count.eql?(1) and responses.first.status.eql?(Response::INITIALIZED)
  end

  def proposal_request_target_price(proposal_request)
    if proposal_request.target_price.to_f > 0
      "%.2f" % proposal_request.target_price
    else
      "-"
    end
  end

  def add_lane_link(rfp_header_form, rfp_header, form_prefix, form_partial_name)
    lane = rfp_header.proposal_requests.build(is_full_load: true,
                                              requester_id: current_company_id)
    lane.consignment_contents.build

    rfp_header_form.fields_for form_prefix, lane, child_index: 'NEW_RECORD' do |form|
      js_script = %q($(this).parent().parent().prev().find("table td.first input").attr("readonly", "readonly").removeAttr("id"); ) +
        %Q($(this).parent().parent().prev().find('table').append('#{escape_javascript(render(partial: '/rfp_headers/' + form_partial_name, locals: { form: form }))}'); ) +
        %q(if($("input[name='proposal_request[is_full_load]']:checked").val() == "false") { $(".lanes_table .ftl").hide(); })

      link_to_function('+ add lane', js_script)
    end
  end

  def proposal_request_excluded_service_providers(proposal_request)
    (proposal_request.requester.vendors -
     [proposal_request.requester] -
     proposal_request.
     responses.
     where("status != ?", Response::CANCELED).
     map { |response| response.service_provider })
  end

  def proposal_content_summary(proposal_request)
    proposal_request.consignment_contents.map(&:description).select(&:present?).join(", ")
  end
end
