class Ct::Settings::GroupsController < Ct::BaseController
  # filter_access_to :all

  before_action :find_group, only: [:edit, :update, :destroy]
  before_action :set_task_type


  def index
    @groups = Ct::Group.where(active: true, company_id: current_user.employed_by)
    @default_group = Ct::Group.where(active: true, company_id: current_user.employed_by).find { |group| group.all_customers_list.blank? && group.vendors_list.blank? }
  end

  def new
    @tags = Tag.where(shipx_customer_id: current_company.shipx_customer)
    @group = Ct::Group.new
  end

  def edit
    @tags = Tag.where(shipx_customer_id: @group.shipx_customer)
  end

  def create
    @group = Ct::Group.new(params[:group].merge({company_id: current_user.employed_by.id,
                                                  vendors_list: params[:group][:vendors_list] || [],
                                                  customers_list: params[:group][:customers_list] || []}))

    if @group.save
      @group.create_tag_for_customer_classification(params[:customer_classification_tags], @group.shipx_customer&.id)
      flash[:success] = 'Group created'
      redirect_to set_task_setting_action(ct_settings_groups_path)
    else
      render action: "new"
    end
  end

  def update
    if @group.update_attributes(params[:group].merge({company_id: current_user.employed_by.id,
                                                  vendors_list: params[:group][:vendors_list] || [],
                                                  customers_list: params[:group][:customers_list] || []}))
      @group.create_tag_for_customer_classification(params[:customer_classification_tags], @group.shipx_customer&.id)
      flash[:success] = 'Group saved'
      redirect_to set_task_setting_action(ct_settings_groups_path)
    else
      render action: "edit"
    end
  end

  def destroy
    @group.deactivate!
    flash[:success] = 'Group deleted'
    redirect_to set_task_setting_action(ct_settings_groups_path)
  end

  protected
  def set_task_type
    if params[:type].present?
      set_menu_to_settings
      @task_type_flag = TASK
    end
  end

  def find_group
    @group = Ct::Group.where(company_id: current_user.employed_by.id).find(params[:id])
  end
end
