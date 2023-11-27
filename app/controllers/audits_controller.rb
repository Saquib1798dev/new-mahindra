class AuditsController < DesktopController
  before_filter :get_quote
  
  def index
    @audits = @quote.audits.to_a.select{ |a| a.action == "update"}
    @response_audits = []
    @quote.quote_service_provider_responses.each do |response|
      @audits.push(*response.audits)
    end
    @audits.sort! do |a,b|
      ret = (a.created_at <=> b.created_at )
      if ret == 0  then
        ret = a.auditable_type <=> b.auditable_type
      end
      if ret == 0 then
        ret = a.version <=> b.version
      end
      ret
    end



    @audited_fields = []

    @audits.each do |a|
      @audited_fields.push(*(a.changes.keys))
    end
    (@audited_fields.sort! { |a,b| a.to_s <=> b.to_s  }).uniq!
    
    respond_to do |format|
      format.html # index.html.erb
      format.xml { render :xml => @audits }
    end

  end
 private

 def get_quote
   # TODO Make it more efficient. Add a method to just query ids and not the complete
   # records.
   @quote = Quote.find(params[:quote_id])
   company_id = current_user.employed_by.id
   if @quote.shipper_id != company_id then
     sp_responses = @quote.quote_service_provider_responses.where(:service_provider_id => company_id).all
     if sp_responses.length == 0 then
       @quote = nil
     end
   end
   if @quote.nil? then
         flash[:error] = "This is restricted area"
        access_denied
   end
  end
end
