class ApplicationController < ActionController::Base
  inertia_share do
    {
      meta: page_meta,
      auth: {
        user: current_user && { id: current_user.id, email: current_user.email }
      }
    }
  end

  private

  def authenticate_user!
    redirect_to root_path unless user_signed_in?
  end

  def current_user
    Current.user || authenticate_user_from_session
  end
  helper_method :current_user

  def authenticate_user_from_session
    User.find_by(id: session[:user_id])
  end

  def user_signed_in?
    current_user.present?
  end
  helper_method :user_signed_in?

  def login(user)
    Current.user = user
    reset_session
    session[:user_id] = user.id
  end

  def logout
    Current.user = nil
    reset_session
  end

  # Share the initial Rails head with Inertia for subsequent visits.
  def set_meta(title: nil, description:, path: request.path, image: nil, type: "website")
    title = title ? "#{title} - Josh Pigford" : "Josh Pigford"
    description = description.to_s.squish.truncate(160, separator: " ")
    image = image.presence || "https://joshpigford.com/meta.png"
    @page_meta = {
      "title" => title, "description" => description,
      "og:url" => "https://joshpigford.com#{path}", "og:type" => type,
      "og:title" => title, "og:description" => description, "og:image" => image,
      "twitter:card" => "summary_large_image", "twitter:title" => title,
      "twitter:description" => description, "twitter:image" => image
    }
  end

  def page_meta
    @page_meta || { "robots" => "noindex" }
  end
  helper_method :page_meta
end
