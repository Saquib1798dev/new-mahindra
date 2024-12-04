class SavedSearch < ActiveRecord::Base

  include Rack::Utils
  # stampable
  XAPIAN                 = 'xapian'
  ENGINE_TYPES           = [XAPIAN]

  belongs_to             :creator_company, :class_name => 'Company', :foreign_key => 'creator_company_id'
  validates_presence_of  :model_name, :engine_type, :name, :referer
  validates_presence_of  :query, :message => "^Query can't be blank"
  validates_inclusion_of :engine_type, :in => ENGINE_TYPES
  #before_validation      :set_query

  before_create          :stamp_facility_and_privilege_group_id

  #this method was overriden and used here derived from the gem source
  def self.instance_method_already_implemented?(method_name)
    #we override this method because we have attribute we this name and we want to keep it in rails 5 
    return false if method_name.to_s == 'model_name'
  end


  def entity
    if @entity.blank?
      controller, action = referer.split('#') if referer.present?
      if controller.present? && action.present?
        if controller == 'quotes' && action == 'bookings'
          @entity = 'Confirmed/Pickup Requests'
        elsif controller == 'quotes' && action == 'index'
          @entity = 'Requests'
        elsif controller == 'consignments' && action == 'index'
          @entity = 'Consignments'
        elsif controller == 'consignments' && action == 'deliveries' 
          @entity = 'Deliveries'
        elsif model_name == 'ReceivedMessage' || model_name == 'SentMessage'
          @entity = 'Tasks/Messages'
        elsif model_name == 'Payment'
          tab = parse_nested_query(action.split('?')[1])['tab']
          @entity = tab == "receipts" ? 'Receipt' : 'Payment'
        else
          @entity = entity_name
        end
      else
        @entity = entity_name
      end
    end
    @entity
  end

  def entity_name
    if model_name == 'Quote'
      @entity = 'Pickup Request'
    elsif model_name == 'ProposalRequest'
      @entity = 'RFP'
    elsif model_name == 'Lr'
      @entity = 'Consignment'
    else
      #o
      #@entity = model_name.humanize
      @entity =  model_name.humanize
    end
  end

  def execution_query(user)
    if query.present? && creator_company_id.present? && referer.present?
      controller, action = referer.split('#') if referer.present?
      if model_name == 'Payment'
        q = query.dup
        q = "#{q} payment_date:#{1.month.ago.strftime("%Y%m%d")}..#{DateTime.now.strftime("%Y%m%d")}"
        tab = parse_nested_query(action.split('?')[1])['tab']
        q = (tab == "receipts" ?  "recipient:#{creator_company.id} " : "sender:#{creator_company.id} ") + q
        return q
      end
      if creator_company.is_a?(ServiceProvider)
        if model_name.camelize == 'Lr'
          q = query.dup
          regex = /\[\s*location\s*:\s*(\S+)\s*\]/
          current_location_match_data = q.match(regex) # format [location: string]
          q.sub!(regex, '')
          q = "location:#{current_location_match_data[1]} #{q}" if current_location_match_data
          return "(service_provider:#{creator_company_id} OR mediator:#{creator_company_id})" + 
                    user.add_data_security_to_lr_search + 
                    " AND (#{q})"
        elsif model_name.camelize == 'Quote'
          return "(service_provider:#{creator_company_id} OR mediator:#{creator_company_id}) #{query}"
        elsif model_name == 'Challan, Lr'
          q= query.dup
          return "(customer:(#{user.employed_by.id}) AND #{q}"
        end
      elsif creator_company.is_a?(Shipper)
        if model_name.camelize == 'Lr'
          q = query.dup
          regex = /\[\s*location\s*:\s*(\S+)\s*\]/
          current_location_match_data = q.match(regex) # format [location: string]
          q.sub!(regex, '')
          q = "location:#{current_location_match_data[1]} #{q}" if current_location_match_data
          return "reference1:N AND (customer:#{creator_company_id} OR sender:#{creator_company_id} OR recipient:#{creator_company_id}) #{q}"
        elsif model_name.camelize == 'Quote'
          if referer.downcase == 'quotes#index'
            return "(sender:#{creator_company_id} OR recipient:#{creator_company_id}) booked_status:not_booked #{query}"
          elsif referer.downcase == 'quotes#bookings'
            return "(sender:#{creator_company_id} OR recipient:#{creator_company_id}) booked_status:booked #{query}"
          else
            return "(sender:#{creator_company_id} OR recipient:#{creator_company_id}) #{query}"
          end
          return
        elsif model_name == 'Challan, Lr'
          q= query.dup
          return "(customer:(#{user.employed_by.id}) AND #{q}"
        end
      end
      if model_name.camelize == 'SentMessage'
        return "(sender:#{creator.try(:facility_id)}) #{query}"
      elsif model_name.camelize == 'ReceivedMessage'
        return "(recipient:#{creator.try(:facility_id)}) #{query}"
      end
      return query
    else
      ""
    end
  end

  def stamp_facility_and_privilege_group_id
if creator.present?
    self.facility_id = creator.facility_id
    self.privilege_group_id = creator.privilege_group_id
end
  end

  def records_count(user)
    return 0 if user.blank?
    fetch_and_save_count(user) if refresh_count?(user)
    search_count.to_i
  end
  
  def refresh_count?(user)
    (count_recorded_at.present? && count_recorded_at < 10.minutes.ago) || count_recorded_at.nil?
  end

  def fetch_and_save_count(user)
    #count = ActsAsXapian::Search.new(model_name.split(',').map(&:strip).map(&:constantize), execution_query(user)).matches_estimated
    count = ActsAsXapian::Search.new("Lr".split(',').map(&:strip).map(&:constantize), execution_query(user)).matches_estimated
    self.update_attributes(search_count: count, count_recorded_at: Time.now)
  end

end

# == Schema Information
#
# Table name: saved_searches
#
#  id                 :integer          not null, primary key
#  name               :string(40)
#  query              :string(150)
#  model_name         :string(25)
#  engine_type        :string(10)
#  creator_company_id :integer
#  creator_id         :integer
#  updater_id         :integer
#  created_at         :datetime
#  updated_at         :datetime
#  referer            :string(80)
#  privilege_group_id :integer
#  facility_id        :integer
#  search_count       :integer
#  count_recorded_at  :datetime
#
# Indexes
#
#  index_saved_searches_on_facility_id_and_privilege_group_id  (facility_id,privilege_group_id)
#
