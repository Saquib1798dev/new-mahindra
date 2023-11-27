class PasswordHistory < ActiveRecord::Base
  
  belongs_to :user

end

# == Schema Information
#
# Table name: password_histories
#
#  id               :integer          not null, primary key
#  user_id          :integer
#  crypted_password :string(40)
#  salt             :string(40)
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  creator_id       :integer
#  updater_id       :integer
#
# Indexes
#
#  index_password_histories_on_user_id  (user_id)
#
