```text
C:.
|   app.dart
|   firebase_options.dart
|   main.dart
|   
+---core
|   +---constants
|   |       api_config.dart
|   |       
|   +---router
|   |       app_router.dart
|   |       
|   +---theme
|   |       app_colors.dart
|   |       app_theme.dart
|   |       
|   \---utils
|           date_utils.dart
|           location_utils.dart
|           logger.dart
|           
+---data
|   +---dtos
|   |       node_dtos.dart
|   |       parse_utils.dart
|   |       
|   +---models
|   |       app_models.dart
|   |       user_model.dart
|   |       
|   +---repositories
|   |       campaign_repository.dart
|   |       donation_repository.dart
|   |       gallery_repository.dart
|   |       material_repository.dart
|   |       notification_repository.dart
|   |       punto_recojo_repository.dart
|   |       repo_utils.dart
|   |       user_repository.dart
|   |       
|   \---services
|           auth_service.dart
|           cloudinary_service.dart
|           fcm_service.dart
|           geocoding_service.dart
|           http_client.dart
|           node_api.dart
|           report_pdf_service.dart
|           report_service.dart
|           
+---presentation
|   +---layouts
|   |       shell_layout.dart
|   |       
|   +---navigation
|   +---screens
|   |   +---admin
|   |   |       admin_dashboard_screen.dart
|   |   |       campaign_admin_screen.dart
|   |   |       campaign_form_screen.dart
|   |   |       delivery_points_admin_screen.dart
|   |   |       donation_admin_screen.dart
|   |   |       evento_form_screen.dart
|   |   |       gallery_admin_screen.dart
|   |   |       pickup_events_admin_screen.dart
|   |   |       punto_form_screen.dart
|   |   |       user_management_screen.dart
|   |   |       
|   |   +---campaign
|   |   |       campaign_detail_screen.dart
|   |   |       
|   |   +---donation
|   |   |       edit_donation_screen.dart
|   |   |       my_donations_screen.dart
|   |   |       register_toy_screen.dart
|   |   |       
|   |   +---home
|   |   |       home_screen.dart
|   |   |       
|   |   +---impact
|   |   |       impacto_ambiental_screen.dart
|   |   |       mi_huella_ecologica_screen.dart
|   |   |       
|   |   +---login
|   |   |       login_screen.dart
|   |   |       register_screen.dart
|   |   |       
|   |   +---map
|   |   |       map_screen.dart
|   |   |       
|   |   +---notification
|   |   |       notification_screen.dart
|   |   |       
|   |   +---profile
|   |   |       profile_screen.dart
|   |   |       
|   |   +---reports
|   |   |   |   reports_hub_screen.dart
|   |   |   |   report_campaigns_screen.dart
|   |   |   |   report_executive_screen.dart
|   |   |   |   report_impact_screen.dart
|   |   |   |   report_logistics_screen.dart
|   |   |   |   report_rejections_screen.dart
|   |   |   |   report_traceability_screen.dart
|   |   |   |   report_users_screen.dart
|   |   |   |   
|   |   |   \---widgets
|   |   |           report_widgets.dart
|   |   |           
|   |   +---splash
|   |   |       splash_screen.dart
|   |   |       
|   |   \---test
|   |           connectivity_test_screen.dart
|   |           data_layer_test_screen.dart
|   |           
|   \---widgets
|           app_drawer.dart
|           
\---state
        auth_providers.dart
        campaign_providers.dart
        data_providers.dart
        
```
