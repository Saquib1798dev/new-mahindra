class Mobile2::UsersController < Mobile2::Mobile2Controller
  layout 'mobile2'
  skip_before_filter :login_required, only: [:forgot_password, :reset_password_by_email, :reset_expired_password, :change_expired_password]
  
  def profile
    @user = current_user
  end

  def change_profile
    @user = current_user.update_attributes(params[:user])
    if @user
      flash[:success] = "Profile updated successfully."
      redirect_to profile_mobile2_user_path(current_user)
    else
      flash[:warning] = "Profile not updated successfully"
      respond_to do |format|
        format.html { redirect_to profile_mobile2_user_path(current_user)}
      end         
    end   
  end  

  def password
     @user = current_user     
  end

  def change_password
    if current_user && current_user.update_attributes(params[:user])
      flash[:success] = "Password updated successfully."
      redirect_to password_mobile2_user_path(current_user)
    else
      flash[:warning] = "Password and Confirm Password should be same"
      respond_to do |format|
        format.html { redirect_to profile_mobile2_user_path(current_user)}
      end         
    end
  end  

  def forgot_password
  end

  def reset_expired_password
     @body_id = 'body-logged-out'
  end

  def change_expired_password
    return unless params[:id].present?
    user = User.find(params[:id]) 
    if params[:user][:current_password].present? && !user.authenticated?(params[:user][:current_password])
      flash[:error] = "Current Password does not match."
      redirect_to reset_expired_password_mobile2_users_url(id: user.id)
    else
      _params = (params[:user] || {}).slice(:password, :password_confirmation)
      user.update_attributes(_params)
      if user.errors.empty?
        flash[:success] = "Password updated successfully."
        redirect_to new_mobile2_session_path
      else
        flash[:error] = user.errors.full_messages.join(". ")
        redirect_to reset_expired_password_mobile2_users_url(id: user.id)
      end
    end  
    
  end

  def reset_password_by_email
    user = User.find_by_email(params[:email])
    if params[:user][:captcha] == SimpleCaptcha::SimpleCaptchaData.where(key: params[:user][:captcha_key]).first.try(:[], :value)
      if user
        if user.is_tt? || user.employed_by.active?
          if user.send_reset_password_by_email
            flash[:success] = "Your password has been reset. Please check your email."
            redirect_to new_mobile2_session_path
          else
            flash[:error]=user.errors.full_messages.join(', ')
            redirect_to forgot_password_mobile2_users_path
          end
        else
          flash[:error] = "Your account is still waiting for approval."
          redirect_to forgot_password_mobile2_users_path
        end
      else
        flash[:error] = "No account with this email found."
        redirect_to forgot_password_mobile2_users_path
      end
    else
      flash[:error] = "Captcha incorrect."
      redirect_to forgot_password_mobile2_users_path
    end
  end
end

