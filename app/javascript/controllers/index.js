import { application } from "controllers/application"
import AutosaveController from "controllers/autosave_controller"
import CopyController from "controllers/copy_controller"
import CountupController from "controllers/countup_controller"
import DashboardAttentionController from "controllers/dashboard_attention_controller"
import DialogController from "controllers/dialog_controller"
import DisclosureController from "controllers/disclosure_controller"
import DashboardExplorerController from "controllers/dashboard_explorer_controller"
import DraftController from "controllers/draft_controller"
import DraftFirstController from "controllers/draft_first_controller"
import EmailChangeController from "controllers/email_change_controller"
import ErrorExportController from "controllers/error_export_controller"
import EnvironmentSelectController from "controllers/environment_select_controller"
import FrameRefreshController from "controllers/frame_refresh_controller"
import FrameTabsController from "controllers/frame_tabs_controller"
import HelloController from "controllers/hello_controller"
import InboxController from "controllers/inbox_controller"
import LandingController from "controllers/landing_controller"
import LocalTimeController from "controllers/local_time_controller"
import NavController from "controllers/nav_controller"
import PerformanceBreakdownController from "controllers/performance_breakdown_controller"
import ProductTourController from "controllers/product_tour_controller"
import ProjectInsightsController from "controllers/project_insights_controller"
import ProjectSearchController from "controllers/project_search_controller"
import RepositoryPickerController from "controllers/repository_picker_controller"
import RevealController from "controllers/reveal_controller"
import RetentionArchiveController from "controllers/retention_archive_controller"
import RetentionCostController from "controllers/retention_cost_controller"
import ScreenshotsSliderController from "controllers/screenshots_slider_controller"
import StacktraceController from "controllers/stacktrace_controller"
import TabsController from "controllers/tabs_controller"
import UnlockController from "controllers/unlock_controller"

application.register("autosave", AutosaveController)
application.register("copy", CopyController)
application.register("countup", CountupController)
application.register("dashboard-attention", DashboardAttentionController)
application.register("dialog", DialogController)
application.register("disclosure", DisclosureController)
application.register("dashboard-explorer", DashboardExplorerController)
application.register("draft", DraftController)
application.register("draft-first", DraftFirstController)
application.register("email-change", EmailChangeController)
application.register("error-export", ErrorExportController)
application.register("environment-select", EnvironmentSelectController)
application.register("frame-refresh", FrameRefreshController)
application.register("frame-tabs", FrameTabsController)
application.register("hello", HelloController)
application.register("inbox", InboxController)
application.register("landing", LandingController)
application.register("local-time", LocalTimeController)
application.register("nav", NavController)
application.register("performance-breakdown", PerformanceBreakdownController)
application.register("product-tour", ProductTourController)
application.register("project-insights", ProjectInsightsController)
application.register("project-search", ProjectSearchController)
application.register("repository-picker", RepositoryPickerController)
application.register("reveal", RevealController)
application.register("retention-archive", RetentionArchiveController)
application.register("retention-cost", RetentionCostController)
application.register("screenshots-slider", ScreenshotsSliderController)
application.register("stacktrace", StacktraceController)
application.register("tabs", TabsController)
application.register("unlock", UnlockController)
