with Experiments;
with Survival;
with Ada.Text_IO; use Ada.Text_IO;

package Csv_Export is

   Csv : File_Type;  
   Experiment : Experiments.Experiment_Mode;

   procedure Write_Episode
      (Report : Experiments.Episode_Report);
   
   procedure Write_File (File_Name : String; 
      Experiment : Experiments.Experiment_Mode);
   
end Csv_Export;