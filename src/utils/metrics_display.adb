with Ada.Strings.Fixed;
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Float_Text_IO; 
with Ada.Strings;
with Survival;

package body Metrics_Display is 


   function Pct (Value : Float) return String
   is
      Buffer : String (1 .. 8); 
   begin
      Ada.Float_Text_IO.Put (Buffer, Value, Aft => 1, Exp => 0);
      return Ada.Strings.Fixed.Trim (Buffer, Ada.Strings.Both) & "%";
   end Pct;

   procedure Display_Metrics (Metrics : Monitor) is
   begin
      Display_Episodes_Metrics (Metrics);
      Display_Steps_Metrics (Metrics);
   end Display_Metrics;

   procedure Display_Episodes_Metrics (Metrics : Monitor) is 
   begin
      Put_Line ("========== Episodes Metrics ============");

      Put_Line ("Episodes:" & Training_Metrics.Counter'Image
                  (Training_Metrics.Episodes (Metrics)));
      Put_Line ("Wins:" & Training_Metrics.Counter'Image
                  (Training_Metrics.Wins (Metrics))
                & " | Deaths:" & Training_Metrics.Counter'Image
                  (Training_Metrics.Deaths (Metrics)));
      Put_Line ("Win rate:" & Float'Image (Training_Metrics.Win_Rate (Metrics)) & "%");
      Put_Line ("Average end day:"
                & Float'Image (Training_Metrics.Average_End_Day (Metrics)));
      Put_Line ("Average reward:"
                & Float'Image (Training_Metrics.Average_Reward (Metrics)));
      Put_Line ("Best reward:"
                & Integer'Image (Training_Metrics.Best_Reward (Metrics)));

      Put_Line ("==============================");
   end Display_Episodes_Metrics;

   procedure Display_Steps_Metrics (Metrics : Monitor) is
   begin
      Put_Line ("========== STEPS METRICS ============");
      Put_Line ("Steps:" & Training_Metrics.Counter'Image
                  (Training_Metrics.Steps (Metrics))
                & " | Average per episode:"
                & Float'Image (Training_Metrics.Average_Steps (Metrics)));
      Put_Line ("Random choices: "
                & Pct (Training_Metrics.Random_Choice_Rate (Metrics)));
      for A in Survival.Action loop
         Put_Line ("  " & Survival.Action'Image (A) & ": "
                   & Pct (Training_Metrics.Action_Share (Metrics, A)));
      end loop;
      Put_Line ("======================================");
   end Display_Steps_Metrics;
end Metrics_Display;