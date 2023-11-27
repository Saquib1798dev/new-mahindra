require File.dirname(__FILE__) + '/../test_helper'

class ProductTest < ActiveSupport::TestCase
  test "should be invalid without name" do
    assert_no_difference 'Product.count' do
      p = Product.new(valid_product_attributes.except(:name))
      assert p.invalid?
      assert !p.save
      assert p.errors.on(:name)
    end
  end

  test "should be invalid without shipper" do
    assert_no_difference 'Product.count' do
      p = Product.new(valid_product_attributes.except(:shipper))
      assert p.invalid?
      assert !p.save
      assert p.errors.on(:shipper_id)
    end
  end

  test "should create a valid shipper" do
    assert_difference 'Product.count' do
      p = Product.new(valid_product_attributes)
      assert p.valid?
      assert p.save
      assert p.errors.empty?
    end
  end

  protected
  def valid_product_attributes
    { :name => 'Garments', :shipper => companies(:eshop) }
  end
end

# == Schema Information
#
# Table name: products
#
#  id                  :integer(4)      not null, primary key
#  shipper_id          :integer(4)
#  name                :string(255)
#  uom                 :string(255)
#  length              :string(255)
#  width               :string(255)
#  height              :string(255)
#  unit_type           :string(255)
#  unit_weight         :float
#  unit_weight_measure :string(10)
#  notes               :text
#

