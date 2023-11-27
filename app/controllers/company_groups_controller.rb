class CompanyGroupsController < ApplicationController
  before_filter :service_provider_login_required
  before_filter :get_company_group, except: [:new, :create, :index, :search, :ajax_new, :ajax_create]

  def index
    @company_groups = CompanyGroup.where(holder_id: params[:holder_id])
    @company_groups = @company_groups.order('created_at DESC').paginate(page: params[:page], per_page: 30)
  end

  def new
    @company_group = CompanyGroup.new
    render_facebox_block
  end

  def create
    @company_group = CompanyGroup.new(params[:company_group])
    if @company_group.save
      flash[:notice] = "Successfully #{@company_group.name} company group is created"
      redirect_to params[:return_url]+"&&#{@company_group.id}"
    else
      render action: "new"
    end
  end

  def ajax_new
    @company_group = CompanyGroup.new
    @type = params[:type]
    render_facebox_block
  end

  def ajax_create
    flag = true
    @company_group = CompanyGroup.new(params[:company_group])
    @type = params[:company_type]
    flag = @company_group.save
    respond_to do |format|
      if flag.present?
        @company_groups = CompanyGroup.fetch_company_group_list(current_user.employed_by.id, @type)
        format.js
      else
        format.js { render_to_facebox :template => "/company_groups/ajax_new", :msg => @company_group.errors.full_messages.safe_join_for_html('<br/>') }
      end
    end
  end

  def edit
    render_facebox_block
  end

  def update
    if @company_group.update_attributes!(params[:company_group])
      flash[:notice] = "Successfully #{@company_group.name} company group is Updated"
      redirect_to company_groups_path(:holder_id => params[:holder_id])
    else
      render action: "edit"
    end
  end

  def destroy
    if @company_group.present?
      CompanyGroup.transaction do
        @company_group.companies.map{|c| c.update_attributes(company_group_id: nil)}
        @company_group.destroy
      end
      flash[:notice] = "Successfully #{@company_group.name} company group is Deteted"
    else
      flash[:notice] = "Not found #{@company_group.name} company group"
    end
    redirect_to company_groups_path(:holder_id => params[:holder_id])
  end

  def search
    company_groups = CompanyGroup.where(holder_id: current_company.id).where("name like ? or description like ?", "%#{params[:q]}%", "%#{params[:q]}%")
    @company_groups = company_groups.paginate(page: params[:page], per_page: 30)
    render :action => 'index', :holder_id => current_company.id
  end

  private

  def get_company_group
    @company_group = CompanyGroup.find(params[:id])
  end

end
