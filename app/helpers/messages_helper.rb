module MessagesHelper
  def show_task_icon(bool_value)
    image_tag('task.png', :alt => 'task', :title => 'task', :class=> 'tipsy_tag') if bool_value
  end

  def yank_and_archive_link(message_detail, tag_type="span", url_base="transaction")
    if message_detail.yank_and_archiveable?(current_user)
      received_message = message_detail.received_message_for(current_user)
      out = safe_empty_string
      url = url_base == 'transaction' ? "message_path" : "remote_update_message_path"
      if received_message.present?
        if !message_detail.is_task || !message_detail.closed?
          if received_message.yanked?
            out << content_tag(tag_type,link_to_with_remote_and_spinner("Release", :url => send(url, received_message, :yank => 'false'),
                                                               :html => {:id => "release_message_r_#{received_message.id}"},
                                                               :method => :put))
          elsif !received_message.closed?
            out << content_tag(tag_type,link_to_with_remote_and_spinner("Own", :url => send(url, received_message, :yank => 'true'),
                                                             :html => {:id => "yank_message_r_#{received_message.id}"},
                                                             :method => :put))
          end
        end
        if !message_detail.is_task
          if received_message.closed?
            #out << content_tag(tag_type, link_to_with_remote_and_spinner("Open", :url => send(url, received_message, :state => 'unarchive'),
            #                                                     :html => {:id => "open_message_r_#{received_message.id}"},
            #                                                     :method => :put))
          else
            out << content_tag(tag_type, link_to_with_remote_and_spinner("Archive", :url => send(url, received_message, :state => 'archive'),
                                                                 :html => {:id => "archive_message_r_#{received_message.id}"},
                                                                 :method => :put))
          end
        end
      end
      out
    end
  end

  def yanked_by(message_detail)
    if message_detail.yank_and_archiveable?(current_user)
      received_message = message_detail.received_message_for(current_user)
      if received_message.present? && received_message.yanked?
        content_tag("tr", "<td><strong>Owned by</strong></td><td> ".html_safe + "#{received_message.yanker.name}" + "</td>".html_safe) #Safe
      end
    end
  end

  def task_status(message_detail)
    if message_detail.is_task
      "<span class='highlight' id='message_detail_status_#{message_detail.id}'>".html_safe + "#{message_detail.state.humanize}" + "</span>".html_safe #Safe
    end
  end

  def task_links(message_detail, tag_type="span", url_base="transaction")
    if message_detail.is_task && message_detail.actionable?(current_user)
      out = safe_empty_string
      if url_base == INBOX
        url = "remote_task_update_message_path"
        url_option = INBOX
      elsif url_base == OUTBOX
        url = "remote_task_update_message_path"
        url_option = OUTBOX
      else
        url = "task_message_path"
        url_option = nil
      end
      messageable_type = message_detail.messageable_type_value
      if message_detail.created?
        out << content_tag(tag_type,link_to_with_remote_and_spinner("Start", 
                                                            :url => send(url, message_detail, 
                                                            :messageable_type => messageable_type,
                                                            :messageable_id => message_detail.messageable_id,
                                                            :state => 'start', :type => url_option
                                                            ),
                                                            :html => {:id => "start_task_#{message_detail.id}"},
                                                            :method => :put))
      end
      if message_detail.created? || message_detail.started?
        out << content_tag(tag_type,link_to_with_remote_and_spinner("Finish",
                                                            :url => send(url, message_detail,
                                                            :messageable_type => messageable_type,
                                                            :messageable_id => message_detail.messageable_id,
                                                            :state => 'finish', :type => url_option
                                                            ),
                                                            :html => {:id => "finish_task_#{message_detail.id}"},
                                                            :method => :put))
      end
      out
    end
  end

  def messageable_params(message_detail)
    messageable_type = message_detail.messageable_type_value
    {:messageable_type => messageable_type, :messageable_id => message_detail.messageable_id}
  end

  def messageable_reference(messageable)
    if messageable.present?
      if messageable.is_a?(User)
      elsif messageable.is_a?(Request)
        "Request: #{reference_number(messageable)}"
      elsif messageable.is_a?(ProposalResponse)
        "RFP: #{messageable.request.proposal_request_header.reference}"
      elsif messageable.respond_to?(:number)
        "#{messageable.class.name} #{messageable.number}"
      elsif messageable.is_a?(Payment)
        "#{messageable.shipx_payment_reference}"
      elsif messageable.is_a?(Ct::Task) 
         messageable.trackable.class == MarketVehicleAuth ? "#{messageable.trackable.request.try(&:number)}" : "Task: #{messageable.id}"
      elsif messageable.is_a?(Pod)
        "Pod: #{messageable.shipx_reference}"
      else
        "--"
      end
    end
  end

  def messageable_reference_link(messageable)
    if messageable.is_a?(User) || messageable.is_a?(Company) || messageable.is_a?(Inventory) || messageable.is_a?(FileUpload) || messageable.is_a?(Attachment)
      '--'
    else
      link_to(messageable_reference(messageable), messageable_link(messageable))
    end
  end

  def options_for_message_type(message_types, selected=nil)
    options = message_types.map do |type, task_only|
      [type.humanize, type, "data-task-only" => task_only]
    end
    options_for_select(options, { selected: selected })
  end
end
