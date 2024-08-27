class ProvisionPeriod < ActiveRecord::Base
  CREATED = 'created'
  CLOSED  = 'closed'
  
  belongs_to :company
  has_many   :events, :as => :eventable,  :dependent => :destroy
  has_many   :provision_details, dependent: :destroy
  has_many   :revenue_provision_details, -> { where({ type: ProvisionDetail::REVENUE })}, source: :provision_detail,  class_name: "ProvisionDetail"
  has_many   :cost_provision_details, -> { where({ type: ProvisionDetail::COST })}, source: :provision_detail,  class_name: "ProvisionDetail"
  has_many   :failed_provision_details, -> { where({ status: ProvisionDetail::FAILED })}, source: :provision_detail,  class_name: "ProvisionDetail"
  validates_presence_of :start_date, :end_date, :company_id, :status
  validate              :validate_date_range, if: Proc.new { |pp| pp.start_date_changed? || pp.end_date_changed? || pp.company_id_changed?}
 
  def react_data_json(current_user=nil)
    {period: "#{Lr.formatted_date2(start_date)} to #{Lr.formatted_date2(end_date)}", id: self.id, status: status.humanize, details_size: provision_details_count(current_user),
     revenue_size: revenue_provision_details_count(current_user), cost_size: cost_provision_details_count(current_user), failed_size: failed_provision_details_count(current_user)}
  end

  def revenue_provision_details_count(current_user=nil)
    if current_user.blank? || current_user.has_privilege?(:search_consignment_across_facilities)
      query = revenue_provision_details
    else
      query = revenue_provision_details.where(internal_order_id: current_user.subscribed_internal_order_ids) 
    end
    query.count
  end

  def cost_provision_details_count(current_user=nil)
    if current_user.blank? || current_user.has_privilege?(:search_consignment_across_facilities)
      query = cost_provision_details
    else
      query = cost_provision_details.where(internal_order_id: current_user.subscribed_internal_order_ids) 
    end
    query.count
  end

  def failed_provision_details_count(current_user=nil)
    if current_user.blank? || current_user.has_privilege?(:search_consignment_across_facilities)
      query = failed_provision_details
    else
      query = failed_provision_details.where(internal_order_id: current_user.subscribed_internal_order_ids) 
    end
    query.count
  end

  def provision_details_count(current_user=nil)
    if current_user.blank? || current_user.has_privilege?(:search_consignment_across_facilities)
      query = provision_details
    else
      query = provision_details.where(internal_order_id: current_user.subscribed_internal_order_ids) 
    end
    query.count
  end

  def create_general_event(attrs={})
    self.events.create!(:event_type => attrs[:event_type].presence || Event::GENERAL,
                          :description => attrs[:description].presence || "Provision Period #{Event::CLOSED}",
                          :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name("ProvisionPeriod", attrs[:event_type].presence || Event::GENERAL).try(:id),
                          :reported_by => attrs[:reported_by].presence || nil,
                          :creator_id => self.creator.try(:id),
                          :updater_id => self.creator.try(:id),
                          :occurred_at => attrs[:occurred_at].presence || Time.current)
  end

  def close!(attrs={})
    ProvisionPeriod.transaction do
      update_attributes!({active: false, status: ProvisionPeriod::CLOSED})
      create_general_event(attrs)
    end
  end
  
  private
  def validate_date_range
    return errors.add :company_id, "^Date not within Range" if self.start_date.try(:to_date) >= self.end_date.try(:to_date)
    query = ProvisionPeriod.where(company_id: self.company_id).where("start_date <= ? AND end_date > ?", self.end_date.try(:to_date), self.start_date.try(:to_date))
    query = query.where('id != ?', self.id) if !self.id.nil?
    errors.add :company_id, "^Period already exists for company #{company.try(:name)}" if query.present?
  end
end

# == Schema Information
#
# Table name: provision_periods
#
#  id            :integer          not null, primary key
#  start_date    :datetime
#  end_date      :datetime
#  company_id    :integer
#  active        :boolean          default(TRUE)
#  status        :string(60)
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  creator_id    :integer
#  updater_id    :integer
#  total_revenue :decimal(12, 3)
#  total_cost    :decimal(12, 3)
#  ref1          :string(255)
#  ref2          :string(255)
#
# Indexes
#
#  company_and_periods  (start_date,end_date,company_id)
#
