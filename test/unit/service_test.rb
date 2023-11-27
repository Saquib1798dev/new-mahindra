require File.dirname(__FILE__) + '/../test_helper'

class ServiceTest < ActiveSupport::TestCase

  test "should be invalid without name" do
    assert_no_difference 'Service.count' do
      s = Service.new
      assert s.invalid?
      assert !s.save
      assert s.errors.on(:name)
    end
  end

  test "should create a valid FTL service" do
    assert_difference 'Service.count' do
      s = Service.new(:name => 'FTL')
      assert s.valid?
      assert s.save
      assert s.errors.empty?
      assert s.is_full_load
      assert !s.is_partial_load
      assert !s.is_hub_and_spoke
      assert_equal Service.ftl_service, s
    end
  end

  test "should create a valid LTL service" do
    assert_difference 'Service.count' do
      s = Service.new(:name => 'LTL', :is_partial_load => true)
      assert s.valid?
      assert s.save
      assert s.errors.empty?
      assert s.is_partial_load
      assert !s.is_full_load
      assert !s.is_hub_and_spoke
    end
  end

  test "should create a valid hub and spoke service" do
    assert_difference 'Service.count' do
      s = Service.new(:name => 'hub and spoke',
                      :is_partial_load => true,
                      :is_hub_and_spoke => true)
      assert s.valid?
      assert s.save
      assert s.errors.empty?
      assert s.is_partial_load
      assert s.is_hub_and_spoke
      assert !s.is_full_load
    end
  end

  test "should create and destroy service options" do
    s = Service.create(valid_service_attributes)
    assert !s.new_record?
    initial_size =  ServiceOption.count
    assert s.service_options.empty?

    so = s.service_options.create(:name => 'Normal')
    assert_equal 1, s.service_options.size
    assert s.service_options.include?(so)
    size_after_creation = ServiceOption.count
    assert ServiceOption.all.include?(so)
    assert_equal initial_size + 1, size_after_creation

    s.destroy
    size_after_destroy = ServiceOption.count
    assert !ServiceOption.all.include?(so)
    assert_equal initial_size, size_after_destroy
  end

  test "should create valid service_opts string" do
    s = Service.create(valid_service_attributes)
    assert !s.new_record?
    so = s.service_options.create(:name => 'Normal')
    assert !so.new_record?
    assert 'Normal', s.service_opts
    so = s.service_options.create(:name => 'Guaranteed')
    assert !so.new_record?
    assert 'Normal, Guaranteed', s.service_opts
  end
  
  protected
  def valid_service_attributes
    {
     :name => 'LTL',
     :is_partial_load => true,
     :is_hub_and_spoke => false 
    }
  end
end

# == Schema Information
#
# Table name: services
#
#  id               :integer(4)      not null, primary key
#  name             :string(255)
#  is_partial_load  :boolean(1)
#  min_weight       :float
#  max_weight       :float
#  is_hub_and_spoke :boolean(1)
#  created_at       :datetime
#  updated_at       :datetime
#

