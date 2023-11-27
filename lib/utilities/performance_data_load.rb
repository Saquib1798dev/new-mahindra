# Karnataka = 956
# SERL = 955
# TCIL = 959
# Mahaveer = 957
# Rajkamal : 1086
# Relief roadlines : 1209

# Aqua = 1022
# LEF = 1064
# ABC Corp : 905

# Shipx : 935
                    

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")
Rails.env ||= ActiveSupport::StringInquirer.new('development')

PerformanceRating.transaction do
  one_year_ago = 1.year.ago
  time_now = Time.current
  one = CompanyRelationship.find_by_customer_id_and_vendor_id(935, 903).id
  if one.present?
    PerformanceRating.create(:company_relationship_id => one, :start_date => one_year_ago, :end_date => time_now,
                             :parameter => 'Quotes',
                             :requested_count => 24,
                             :fulfilled_count => 18)
  
    PerformanceRating.create(:company_relationship_id => one, :start_date => one_year_ago, :end_date => time_now,
                             :parameter => 'Vehicle Placement',
                             :requested_count => 13,
                             :fulfilled_count => 12)
  
    PerformanceRating.create(:company_relationship_id => one, :start_date => one_year_ago, :end_date => time_now,
                             :parameter => 'On Time Delivery',
                             :requested_count => 12,
                             :fulfilled_count => 9)
  
    PerformanceRating.create(:company_relationship_id => one, :start_date => one_year_ago, :end_date => time_now,
                             :parameter => 'Safe Delivery',
                             :requested_count => 12,
                             :fulfilled_count => 11)
  
  end

  two = CompanyRelationship.find_by_customer_id_and_vendor_id(935, 973).id
  if two.present?
    PerformanceRating.create(:company_relationship_id => two, :start_date => one_year_ago, :end_date => time_now,
                             :parameter => 'Quotes',
                             :requested_count => 13,
                             :fulfilled_count => 12)
  
    PerformanceRating.create(:company_relationship_id => two, :start_date => one_year_ago, :end_date => time_now,
                             :parameter => 'Vehicle Placement',
                             :requested_count => 8,
                             :fulfilled_count => 8)
  
    PerformanceRating.create(:company_relationship_id => two, :start_date => one_year_ago, :end_date => time_now,
                             :parameter => 'On Time Delivery',
                             :requested_count => 8,
                             :fulfilled_count => 7)
  
    PerformanceRating.create(:company_relationship_id => two, :start_date => one_year_ago, :end_date => time_now,
                             :parameter => 'Safe Delivery',
                             :requested_count => 8,
                             :fulfilled_count => 8)
  end
  
  three = CompanyRelationship.find_by_customer_id_and_vendor_id(935, 1193).id
  if three.present?
    PerformanceRating.create(:company_relationship_id => three, :start_date => one_year_ago, :end_date => time_now,
                             :parameter => 'Quotes',
                             :requested_count => 9,
                             :fulfilled_count => 9)
  
    PerformanceRating.create(:company_relationship_id => three, :start_date => one_year_ago, :end_date => time_now,
                             :parameter => 'Vehicle Placement',
                             :requested_count => 8,
                             :fulfilled_count => 8)
  
    PerformanceRating.create(:company_relationship_id => three, :start_date => one_year_ago, :end_date => time_now,
                             :parameter => 'On Time Delivery',
                             :requested_count => 8,
                             :fulfilled_count => 8)
  
    PerformanceRating.create(:company_relationship_id => three, :start_date => one_year_ago, :end_date => time_now,
                             :parameter => 'Safe Delivery',
                             :requested_count => 8,
                             :fulfilled_count => 8)
  end
  
  four = CompanyRelationship.find_by_customer_id_and_vendor_id(935, 1194).id
  if four.present?
    PerformanceRating.create(:company_relationship_id => four, :start_date => one_year_ago, :end_date => time_now,
                             :parameter => 'Quotes',
                             :requested_count => 15,
                             :fulfilled_count => 10)
  
    PerformanceRating.create(:company_relationship_id => four, :start_date => one_year_ago, :end_date => time_now,
                             :parameter => 'Vehicle Placement',
                             :requested_count => 10,
                             :fulfilled_count => 8)
  
    PerformanceRating.create(:company_relationship_id => four, :start_date => one_year_ago, :end_date => time_now,
                             :parameter => 'On Time Delivery',
                             :requested_count => 8,
                             :fulfilled_count => 6)
  
    PerformanceRating.create(:company_relationship_id => four, :start_date => one_year_ago, :end_date => time_now,
                             :parameter => 'Safe Delivery',
                             :requested_count => 8,
                             :fulfilled_count => 7)
  end
end

