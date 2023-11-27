# == Schema Information
#
# Table name: saved_reports
#
#  id                    :integer          not null, primary key
#  name                  :string(40)
#  referer               :string(80)
#  base_report_name      :string(80)
#  report_template       :text
#  creator_company_id    :integer
#  is_public             :boolean
#  creator_id            :integer
#  updater_id            :integer
#  created_at            :datetime
#  updated_at            :datetime
#  privilege_group_id    :integer
#  periodicity           :string(255)      default("none")
#  send_to               :string(255)      default("--- []\n")
#  privilege_group_list  :string(255)      default("--- []\n")
#  subscribed_users_list :string(255)      default("--- []\n")
#
# Indexes
#
#  index_saved_reports_on_creator_company_id_and_is_public  (creator_company_id,is_public)
#  index_saved_reports_on_creator_id                        (creator_id)
#

class SavedReportsController < DesktopController
  before_filter :set_menu_to_reports,:only=>[:company_report]
  before_filter :get_schedule_pulse, :only => [:show_metabase_schedule_report, :edit_metabase_schedule_report, :update_metabase_schedule_report, :delete_metabase_schedule_report]

  def new
    @report_template   = params[:report_template]
    @referer           = params[:referer]
    @base_report_name  = params[:base_report_name]
    @is_public         = false
    @saved_report      = current_user.saved_reports.build(:report_template => @report_template, :creator_company_id => current_company.try(:id),
                                                      :referer => @referer,
                                                      :base_report_name => @base_report_name,
                                                      :is_public => @is_public,
						      :priority => 100)
    render_facebox_block
  end

  def company_report
    _periodicity = params[:periodicity]
    pcc = CategoryCode.where(id: _periodicity.to_i, category:"ReportPeriodicity", company_id: current_company_id).last if _periodicity.present?
    params[:type] = pcc.try(:name)
    unless params[:search].present?
      unless params[:type].present?
        @type = SavedReport::DAILY
      else
        @type = params[:type] 
      end
      query = current_user.company.saved_reports.where(:periodicity=>@type)
      query = query.where(:is_public=>true) if SavedReport::NONE == @type
    else
      query = current_user.company.saved_reports.where("name like ? OR report_template like ?","%#{params[:search]}%","%#{params[:search]}%")
      @type =''
    end

    @saved_reports = query.paginate :page => params[:page], :per_page => 30
  end

  def update_send_to
    @saved_report = SavedReport.find(params[:id])
    params[:saved_report][:send_to].delete_if(&:blank?)
    params[:saved_report][:additional_emails] =  params[:saved_report][:additional_emails].present? ? params[:saved_report][:additional_emails].split(',').map(&:strip) : []
    _periodicity = params[:saved_report][:periodicity]
    pcc = CategoryCode.where(id: _periodicity.to_i, category:"ReportPeriodicity", company_id: current_company_id).last if _periodicity.present?
    params[:saved_report][:periodicity] = pcc.try(:name)
    if @saved_report.update_attributes(params[:saved_report])
      flash[:notice] = "Report saved"
      redirect_to company_report_saved_report_path(:type=>@saved_report.periodicity)
    else
      render :edit_send_to
    end
  end

  def destroy_report
    @saved_report = SavedReport.find(params[:id])
    respond_to do |format|
      if @saved_report.destroy
        format.html do
          flash[:error] = "Your report was deleted."
          redirect_to company_report_saved_report_path(:type=>@saved_report.periodicity)
        end
        format.js
      else
        format.html do
          flash[:error] = "Could not delete the report."
          redirect_to company_report_saved_report_path(:type=>@saved_report.periodicity)
        end
        format.js do
          flash.now[:error] = "Sorry, could not delete the report."
        end
      end
    end
  end

  def edit_send_to
    @saved_report = SavedReport.find_by_id(params[:id])
    render_facebox_block
  end

  def create
    additional_emails = params[:saved_report][:additional_emails]
    params[:saved_report][:additional_emails] =  params[:saved_report][:additional_emails].present? ? additional_emails.split(',').map(&:strip) : []
    _periodicity = params[:saved_report][:periodicity]
    pcc = CategoryCode.where(id: _periodicity.to_i, category:"ReportPeriodicity", company_id: current_company_id).last if _periodicity.present?
    params[:saved_report][:periodicity] = pcc.try(:name)
    @saved_report = current_user.saved_reports.new(params[:saved_report])
    
    if (params[:report_format] != HTML_FORMAT)
      template = ActiveSupport::JSON.decode(@saved_report.report_template)
      template["report_format"] = params[:report_format]
      @saved_report.report_template = ActiveSupport::JSON.encode(template)
    end

    respond_to do |format|
      if @saved_report.save
        format.html do 
          flash[:notice] = 'Your report was saved successfully.'
          redirect_to entity_path
        end
        format.js do
          flash.now[:notice] = 'Your report was saved successfully.'
        end
      else
        format.html { render :action => 'new'}
        format.js   { render_to_facebox :template => "/saved_reports/new" }
      end
    end
  end

  def edit
    @saved_report = current_user.saved_reports.find(params[:id])
    render_facebox_block
  end

  def statistics
    @saved_report = SavedReport.find_by_id(params[:id])
    @statistics = @saved_report.saved_report_statistics.order('start_time desc').where(start_time: (30.days.ago..Time.now))
    render_facebox_block
  end

  def update_report
    @saved_report = SavedReport.find(params[:saved_report_id])
    type = params[:report_type].to_sym
    @saved_report.report_template = ActiveSupport::JSON.encode(params[type]) if params[type].present?
    @saved_report.save!
    flash[:notice] = "Report saved"
    redirect_to reports_path
  end

  def update
    @saved_report = current_user.saved_reports.find(params[:id])
    template = ActiveSupport::JSON.decode(@saved_report.report_template)
    template["report_format"] = params[:report_format]
    @saved_report.report_template = ActiveSupport::JSON.encode(template)
    params[:saved_report][:privilege_group_list] = nil if params[:saved_report][:privilege_group_list].blank?
    params[:saved_report][:subscribed_users_list] = nil if params[:saved_report][:subscribed_users_list].blank?
    params[:saved_report][:report_template] = @saved_report.report_template
    params[:saved_report][:additional_emails] =  params[:saved_report][:additional_emails].present? ? params[:saved_report][:additional_emails].split(',').map(&:strip) : []
    _periodicity = params[:saved_report][:periodicity]
    pcc = CategoryCode.where(id: _periodicity.to_i, category:"ReportPeriodicity", company_id: current_company_id).last if _periodicity.present?
    params[:saved_report][:periodicity] = pcc.try(:name)
    if @saved_report.update_attributes(params[:saved_report])
      flash[:notice] = "Report saved"
      redirect_to reports_path
    else
      render :edit
    end
  end

  def destroy
    @saved_report = current_user.saved_reports.find(params[:id])
    respond_to do |format|
      if @saved_report.destroy
        format.html do
          flash[:error] = "Your report was deleted."
          redirect_to_referer_or_default dashboard_path
        end
        format.js
      else
        format.html do
          flash[:error] = "Could not delete the report."
          redirect_to_referer_or_default dashboard_path
        end
        format.js do
          flash.now[:error] = "Sorry, could not delete the report."
        end
      end
    end
  end

  def company_scheduled_metabase_report
    @company_id       = params["id"]
    @pulse_templates  = PulseConfig.where(company_id: @company_id, is_active: true).all;
    @scheduled_pulses = ScheduledPulse.where(pulse_config_id: @pulse_templates.map(&:id)).all;
  end

  def enable_or_disable_scheduled_metabase_report
    sp = ScheduledPulse.find_by_id(params[:id])
    if sp.update_attributes!(is_active: params[:toggle_action] == 'enable')
      flash[:notice] = "#{sp&.name} #{params[:toggle_action]}d successfully"
    else
      flash[:error] = "Sorry, could not #{params[:toggle_action]} #{sp.name}"
    end
    redirect_to company_scheduled_metabase_report_saved_report_path(@current_company&.id)
  end

  def show_metabase_schedule_report
    render_facebox_block
  end

  def edit_metabase_schedule_report
    @pulse_config = PulseConfig.find(@scheduled_pulse&.pulse_config_id)
  end

  def update_metabase_schedule_report
    if @scheduled_pulse.update_attributes!(params[:scheduled_pulse])
      flash[:notice] = "#{@scheduled_pulse&.name} updated successfully"
    else
      flash[:error] = "Sorry could not update #{@scheduled_pulse&.name}"
    end
    redirect_to company_scheduled_metabase_report_saved_report_path(@current_company&.id)
  end

  def delete_metabase_schedule_report
    if @scheduled_pulse.present? && @scheduled_pulse.destroy
      flash[:notice] = "scheduled report #{@scheduled_pulse&.name} deleted successfully"
    else
      flash[:error] = "Couldn't delete scheduled report #{@scheduled_pulse&.name} "
    end
    redirect_to company_scheduled_metabase_report_saved_report_path(@current_company&.id)
  end

  def execute_advanced_report
    @advanced_report = ScheduledPulse.find_by_id(params[:id])
    @advanced_report.send_email_to_users_offline
    flash[:notice] = "Email has been triggered with report as attachment or download link."
    redirect_to company_scheduled_metabase_report_saved_report_path(@current_company&.id)
  end

  private

  def get_schedule_pulse
    @scheduled_pulse = ScheduledPulse.find(params[:id])
  end
  
end
