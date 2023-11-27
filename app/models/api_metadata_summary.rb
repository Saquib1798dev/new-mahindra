class ApiMetadataSummary < ActiveRecord::Base
  
  def self.summarize_api_metadata(date)
    a = ApiMetadata.where("created_at >= ? and created_at <= ?" , date.to_date.beginning_of_day, date.to_date.end_of_day).group('controller,
                                                  action, shipx_customer_id, response_http_code').select('controller,
                                                  action,shipx_customer_id, response_http_code, avg(updated_at-created_at) as 
                                                  avg_response_time, count(1) as total')
  end

  def self.invalid_date?(date)
    date.blank? || date.to_date >= Date.today
  end

  def self.summarized_metadata_exists?(date)
    ApiMetadataSummary.where(date: date).any?
  end
  
  def self.insert_api_summarized_data(date)
    raise Exception.new("Data cannot be summarized for a future date or today") if invalid_date?(date)
    return if summarized_metadata_exists?(date)
    summarize_api_metadata(date).map do |a|
      ApiMetadataSummary.create!(shipx_customer_id: a.shipx_customer_id, date: date, controller: a.controller, action: a.action, 
                                response_http_code: a.response_http_code, count: a.total, avg_response_time: a.avg_response_time)
    end
  end

  def self.auto_insert_api_summarized_metadata
    start_date = ApiMetadataSummary.maximum(:date).try(:+, 1.day).presence ||
      ApiMetadata.minimum(:created_at)&.to_date
    return if start_date.blank? || start_date > Date.yesterday
    end_date = start_date + 15.days
    end_date = Date.yesterday if end_date > Date.yesterday
    (start_date..end_date).each { |date| insert_api_summarized_data(date) }
  end 

  def self.delete_api_summarized_data(date)
    ApiMetadataSummary.where(date: date).destroy_all
  end

  def self.refresh_api_summarized_data(date)
    delete_api_summarized_data(date)
    insert_api_summarized_data(date)
  end




end

# == Schema Information
#
# Table name: api_metadata_summaries
#
#  id                 :integer          not null, primary key
#  shipx_customer_id  :integer
#  date               :date
#  controller         :string(255)
#  action             :string(255)
#  response_http_code :integer
#  count              :integer
#  avg_response_time  :decimal(12, 5)
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  creator_id         :integer
#  updater_id         :integer
#
