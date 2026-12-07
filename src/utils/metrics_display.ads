with Training_Metrics; use Training_Metrics;
package Metrics_Display is 

   procedure Display_Metrics (Metrics : Monitor);
   procedure Display_Episodes_Metrics (Metrics : Monitor);
   procedure Display_Steps_Metrics (Metrics : Monitor);

   procedure Display_Interval (Completed : Positive ; Metrics : Monitor);
   procedure Display_Interval_Header;
   procedure Display_Evaluation_Metrics (Metrics : Monitor);
   procedure Display_Learning_Metrics (Metrics : Monitor);
end Metrics_Display;