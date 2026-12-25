# Rails 8 Dashboard Application

A modern dashboard application built with Rails 8, featuring authentication, role-based access control, and a responsive interface in light and dark.

## Features

- 🔐 **Rails Authentication** - Built-in authentication system
- 👥 **Role-Based Access** - Admin and User roles with different dashboards
- 📱 **Responsive Design** - Mobile-first design, from small phones to wide screens
- 🎨 **Light and Dark Themes** - Follows the device until someone chooses one
- 🖼️ **Profile Pictures** - Avatar upload and display functionality
- ⚡ **Hotwire Integration** - Turbo Streams for dynamic interactions
- 🔧 **Modern Stack** - Rails 8, Tailwind CSS, Hotwire, SQLite/MySQL

## Pages

### For users
- **Products**: search and filter the products on sale in their market
- **Create a post**: choose a network, an audience and a tone, then copy the text and download an image

### For admins
- **Overview**: products, people, AI requests, and what needs attention
- **Products**: add, edit and import products, with prices and texts per market
- **People**: add and remove the company's accounts
- **AI usage**: requests and tokens per day, model and person, with a CSV export
- **AI models**: which Claude model writes the posts, and whether Claude is ready

## Getting Started

### Prerequisites
- Ruby 3.1+
- Rails 8+
- SQLite3 (development) or MySQL (production)
- [Claude Code](https://code.claude.com/docs/en/setup), signed in with a Claude plan, to have posts written by Claude

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd dashboard_app
   ```

2. **Install dependencies**
   ```bash
   bundle install
   ```

3. **Set up the database**
   ```bash
   rails db:create db:migrate db:seed
   ```

4. **Start the server**
   ```bash
   rails server
   ```

5. **Visit the application**
   Open http://localhost:3000 in your browser and choose a company, or go straight to one, such as http://acme.localhost:3000

## Demo Accounts

The application comes with pre-seeded demo accounts:

Each company has an admin and a user, both with the password `password123`. For ACME Corp at
http://acme.localhost:3000 they are:

- **Admin**: admin@acme.com
- **User**: user@acme.com

Tech Solutions (techsolutions.localhost) and Global Systems (globalsystems.localhost) follow the same pattern.

## Architecture

### Authentication System
- Custom Rails authentication (no external gems)
- Session-based authentication
- Password encryption with bcrypt
- Role-based authorization

### User Roles
- **Admin**: System management, user oversight, analytics
- **User**: Personal dashboard, activity tracking, profile management

### Database Schema
- **Users Table**: id, email, password_digest, role, profile_picture, timestamps
- **Active Storage**: For profile picture uploads

### Frontend Stack
- **Tailwind CSS v4**: built by `tailwindcss-rails`, without Node. `rails server` rebuilds it in development
- **Hotwire**: Turbo for page updates, Stimulus for behavior, loaded through importmap
- **Responsive Design**: Mobile-first approach

## Configuration

### Posts written by Claude
In development, posts are written by Claude through the Claude Code program on your computer, and count
toward the usage limits of your own Claude plan. There is no API key to set up: install Claude Code, run
`claude auth login`, and check the **AI models** page.

Anthropic allows this for your own use only, not for an app that other people use. That's why it is off in
production (`config.x.claude_plan`), where posts get a standard text. Writing with Claude there needs an API
key, which this app doesn't support yet.

### Database
- **Development/Test**: SQLite3
- **Production**: MySQL (configured in database.yml)

### Themes
Colors are CSS custom properties in `app/assets/tailwind/application.css`, with a light and a dark
value each. Change them there to rebrand the app.

### File Uploads
Profile pictures handled via Active Storage with image processing.

## Deployment

### Production Setup
1. Configure MySQL database in `config/database.yml`
2. Set environment variables:
   ```bash
   export DASHBOARD_APP_DATABASE_PASSWORD="your_password"
   export RAILS_MASTER_KEY="your_master_key"
   ```
3. Precompile assets: `rails assets:precompile`
4. Migrate database: `rails db:migrate RAILS_ENV=production`
5. Start server: `rails server -e production`

### Docker Support
The application includes Docker configuration for containerized deployment.

## Development

### Project Structure
```
app/
├── controllers/
│   ├── application_controller.rb    # Base controller with auth
│   ├── sessions_controller.rb       # Login/logout logic
│   └── dashboard_controller.rb      # Dashboard views
├── models/
│   └── user.rb                     # User model with roles
├── views/
│   ├── layouts/
│   │   ├── application.html.erb    # Main layout
│   │   └── dashboard.html.erb      # Dashboard layout
│   ├── sessions/
│   │   └── new.html.erb           # Login page
│   ├── dashboard/
│   │   ├── index.html.erb         # User dashboard
│   │   └── admin.html.erb         # Admin dashboard
│   └── shared/
│       ├── _navigation.html.erb    # Navigation component
│       └── _toasts.html.erb       # Short confirmations and errors
```

### Key Components

#### Authentication Flow
1. User visits protected route
2. `authenticate_user!` redirects to login if not authenticated
3. Login form processes credentials via `SessionsController#create`
4. Successful login redirects to appropriate dashboard based on role

#### Role-Based Routing
- Admins automatically redirect to `/admin_dashboard`
- Regular users go to `/dashboard`
- Different navigation based on role

#### Responsive Navigation
- Desktop: Fixed sidebar with role-appropriate menu items
- Mobile: Top bar with a menu button that opens the same items
- Theme switch, account and sign out at the bottom of the menu

## Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature-name`
3. Make changes and test thoroughly
4. Commit with descriptive messages
5. Push to your fork and create a Pull Request

## License

This project is open source and available under the MIT License.

## Support

For issues or questions:
1. Check the existing issues on GitHub
2. Create a new issue with detailed information
3. Include steps to reproduce any bugs

---

Built with ❤️ using Rails 8, Tailwind CSS, and Hotwire
