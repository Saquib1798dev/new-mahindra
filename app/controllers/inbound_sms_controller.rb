class InboundSmsController < ApplicationController
  #ssl_required :inbound

  def inbound
    if params[:key] == SHIPX_SMS_KEY
      phone_number = params[:phoneno] || params[:msisdn]
      message      = params[:content].to_s
      if message.present?
        message << "\n--------------------------------\n" + params.map { |k,v| "#{k} => #{v}" }.join("\n")
        message_detail= User.shipx_admin.message_details.build(
          :subject   => "Message from #{phone_number}",
          :body      => message,
          :sender    => User.shipx_admin)
        message_detail.recipients = [User.shipx_admin.facility_id]

        if message_detail.save!
          render :nothing => true, :status => 200
        end
      else
        render :nothing => true, :status => 404
      end
    else
      render :nothing => true, :status => 404
    end
  end

end
