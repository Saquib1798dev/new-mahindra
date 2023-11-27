require File.dirname(__FILE__) + '/../test_helper'

class UserTest < ActiveSupport::TestCase
  def test_should_create_user
    assert_difference 'User.count' do
      user = create_user
      assert !user.new_record?, "#{user.errors.full_messages.to_sentence}"
    end
  end

  def test_should_require_login_or_email
    assert_no_difference 'User.count' do
      u = create_user(:login => nil, :email => nil)
      assert u.errors
    end
  end

  def test_should_require_email_or_mobile_number
    assert_no_difference 'User.count' do
      u = create_user(:email => nil, :mobile_number => nil)
      assert u.errors
    end
  end

  def test_login_should_be_unique
    assert_no_difference 'User.count' do
      u = create_user(:login => User.last.login) # try to use an existing login
      assert u.errors.on(:login)
    end
  end

  def test_email_should_be_unique
    assert_no_difference 'User.count' do
      u = create_user(:email => User.last.email)
      assert u.errors.on(:email)
    end
  end

  def test_should_require_name
    assert_no_difference 'User.count' do
      user = create_user(:name => nil)
      assert user.errors
    end
  end

  def test_should_not_require_password
    assert_difference 'User.count' do
      u = create_user(:password => nil)
      assert !u.new_record?
      assert 6, u.password.length
    end
  end

  def test_should_regenerate_password
    user = User.last # pick a random user
    old_password = user.crypted_password
    user.generate_password
    assert_not_equal user.crypted_password, old_password
  end

  def test_should_not_rehash_password
    user = User.first
    changed_login = "#{user.login}2"
    user.update_attributes(:login => changed_login)
    assert_equal user, User.authenticate(changed_login, 'test')
  end

  def test_should_authenticate_user
    assert_equal users(:dhilon), User.authenticate('dhilon', 'test')
  end

  def test_should_authenticate_user_with_email
    user = User.last
    assert_equal user, User.authenticate(user.email, 'test')
  end

  def test_should_set_remember_token
    users(:dhilon).remember_me
    assert_not_nil users(:dhilon).remember_token
    assert_not_nil users(:dhilon).remember_token_expires_at
  end

  def test_should_unset_remember_token
    users(:dhilon).remember_me
    assert_not_nil users(:dhilon).remember_token
    users(:dhilon).forget_me
    assert_nil users(:dhilon).remember_token
  end

  def test_should_remember_me_for_one_week
    before = 1.week.from_now.utc
    users(:dhilon).remember_me_for 1.week
    after = 1.week.from_now.utc
    assert_not_nil users(:dhilon).remember_token
    assert_not_nil users(:dhilon).remember_token_expires_at
    assert users(:dhilon).remember_token_expires_at.between?(before, after)
  end

  def test_should_remember_me_until_one_week
    time = 1.week.from_now.utc
    users(:dhilon).remember_me_until time
    assert_not_nil users(:dhilon).remember_token
    assert_not_nil users(:dhilon).remember_token_expires_at
    assert_equal users(:dhilon).remember_token_expires_at, time
  end

  def test_should_remember_me_default_two_weeks
    before = 2.weeks.from_now.utc
    users(:dhilon).remember_me
    after = 2.weeks.from_now.utc
    assert_not_nil users(:dhilon).remember_token
    assert_not_nil users(:dhilon).remember_token_expires_at
    assert users(:dhilon).remember_token_expires_at.between?(before, after)
  end

  def test_mobile_number_should_be_valid
    assert_no_difference 'User.count' do
      u = create_user(:mobile_number => "0987654321") # 9 digit number
      assert u.errors
      u = create_user(:mobile_number => "09876a43210")
      assert u.errors
      u = create_user(:mobile_number => "(080) 6650430")
      assert u.errors
    end
    login = User.first.login
    email = "example@example.co"
    assert_difference 'User.count' do
      u = create_user(:login => "#{login}a", :email => "#{email}a", :mobile_number => "098768  54321")
      assert "919876854321", u.mobile_number
    end
    assert_difference 'User.count' do
      u = create_user(:login => "#{login}b", :email => "#{email}b", :mobile_number => "098768-54321")
      assert "919876854321", u.mobile_number
    end
    assert_difference 'User.count' do
      u = create_user(:login => "#{login}c", :email => "#{email}c", :mobile_number => "(0755) 2743123")
      assert "917552743123", u.mobile_number
    end
    assert_difference 'User.count' do
      u = create_user(:login => "#{login}d", :email => "#{email}d", :mobile_number => "(+91) 80 66554300")
      assert "918066554300", u.mobile_number
    end
    assert_difference 'User.count' do
      u = create_user(:login => "#{login}e", :email => "#{email}e", :mobile_number => "+09876543210")
      assert "919876543210", u.mobile_number
    end
  end

  def test_user_should_be_able_to_change_password
    u = users(:fabian)
    u.password = 'fabian12'
    u.password_confirmation = 'fabian12'
    assert u.save
    assert_equal u, User.authenticate(u.login, 'fabian12')
  end

  def test_password_confirmation_should_work
    u = users(:fabian)
    u.password = 'fabian12'
    u.password_confirmation = 'abracadbra'
    assert !u.save
    assert_not_equal u, User.authenticate(u.login, 'fabian12')
    assert_equal u, User.authenticate(u.login, 'test')
  end

  def test_password_confirmation_should_not_be_blank
    u = users(:fabian)
    u.password = 'fabian12'
    u.password_confirmation = ''
    assert !u.save
    assert_not_equal u, User.authenticate(u.login, 'fabian12')
    assert_equal u, User.authenticate(u.login, 'test')
  end

protected
  def create_user(options = {})
    record = User.new({ :name => "Quire", :login => 'quire', :email => 'quire@example.com', :facility_id => facilities(:fe_blr).id }.merge(options))
    record.save
    record
  end
end

# == Schema Information
#
# Table name: users
#
#  id                        :integer(4)      not null, primary key
#  login                     :string(255)
#  email                     :string(255)
#  crypted_password          :string(40)
#  salt                      :string(40)
#  created_at                :datetime
#  updated_at                :datetime
#  remember_token            :string(255)
#  remember_token_expires_at :datetime
#  name                      :string(40)
#  mobile_number             :string(20)
#  facility_id               :integer(4)
#  fax_number                :string(20)
#  creator_id                :integer(4)
#  updater_id                :integer(4)
#  is_management             :boolean(1)
#  designation               :string(25)
#  filter                    :string(255)
#  copy_email                :boolean(1)      default(FALSE)
#  copy_sms                  :boolean(1)      default(FALSE)
#  company_id                :integer(4)
#

