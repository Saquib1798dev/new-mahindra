class ConditionsController < DesktopController
before_filter :management_login_required
before_filter :service_provider_login_required
before_filter :get_condition,  :only => [:edit, :update, :destroy]
#filter_access_to [:edit, :update, :destroy ]

  def new
    @condition = Condition.new
    @condition.condition_attrs = {}
    respond_to do |format|
      format.html # new.html.erb
    end
  end

  def index
    @condition = current_company.conditions
    respond_to do |format|
      format.html # index.html.erb
    end
  end

  def create
    condition_attrs = Hash.new
    params[:condition][:condition_attrs].each do |data|
      condition_attrs[data[:cond_name] ] = data[:cond_value]
    end
    params[:condition].delete(:condition_attrs)
    @condition = Condition.new(params[:condition])
    @condition.condition_attrs = condition_attrs
    @condition.shipx_customer_id = current_company_id
    respond_to do |format|
      begin
      @condition.save!
      rescue Exception => e
        flash[:error] = "#{e.to_s}"
        format.html { render action: "new" }
      else
        format.html { redirect_to conditions_path, notice: 'Condition For Tasks was successfully created.' }
      end
    end
  end

  def edit
  end

  def update
    respond_to do |format|
      condition_attrs = Hash.new
       params[:condition][:condition_attrs].each do |data|
       condition_attrs[data[:cond_name] ] = data[:cond_value]
      end
      params[:condition].delete(:condition_attrs)
      params[:condition][:condition_attrs] = condition_attrs
      begin
      @condition.update_attributes!(params[:condition])
      rescue Exception => e
        flash[:error] = "#{e.to_s}"
        format.html { render action: "edit" }
      else
        format.html { redirect_to conditions_path, notice: 'Condition was successfully updated.' }
      end
    end
  end

  def destroy
    @condition.destroy

    respond_to do |format|
      format.html { redirect_to conditions_path }
    end
  end

  private

  def get_condition
    @condition = current_company.conditions.find(params[:id])
  end
end