class DeliveryFeedbacksController < ApplicationController

  def feedback
   @lr = Lr.where(tracking_hash: params[:th]).last
   if @lr.present?
     if @lr.delivery_feedback_recorded?
       redirect_to delivery_feedbacks_responded_path
     else
      @check_list_header = @lr.delivery_checklist
      @list_details = @check_list_header.check_list_header_details.where(status:'Active') if @check_list_header.present?
      @logo_for_company = Company.where(id: params[:id]).last
     end
    else
      flash[:error] = "Invalid Consignment"
      redirect_back_or_default (consignments_url)
    end
  end

  def create_feedback
    begin
      lr = Lr.where(tracking_hash: params[:th]).last
      
      params[:response_type_id] = lr.id
      params[:response_type] = lr.class.name
      params[:check_list_header_id] = params[:header_id]
      
      delivery_feedback = CheckListResponseHeader.create_or_check_list_response(params)
    rescue Exception => e
        flash[:error] = "#{e.to_s}"
    end

      lr.create_delivery_feedback_event(current_user) if delivery_feedback
      
      if logged_in?
        flash[:notice] = "Successfully recorded delivery feedback."
        redirect_to consignment_path(lr)
      else
        redirect_to delivery_feedbacks_feedback_submission_message_path(th: lr.try(:tracking_hash))
      end
    end


   def feedback_submission_message
    @lr = Lr.where(tracking_hash: params[:th]).last
   end

   def responded
   end

end

