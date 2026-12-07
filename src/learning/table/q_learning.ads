with Ada.Containers;
with Ada.Containers.Ordered_Maps;
with Experience;
with Survival; use Survival;

package Q_Learning is
   type Q_Table is private;

   function Best_Action 
      (Table   : Q_Table;
       State   : Experience.Observation) return Action;

   procedure Update
      (Table   : in out Q_Table;
       Turn    : Experience.Transition;
       TD_Error: out Float);

   function Get_Value (Table  : Q_Table;
                       State  : Experience.Observation;
                       Choice : Action) return Float;

   function Size (Table : Q_Table) return Natural;
   function Key_Space return Positive;

   private
      type Action_Values is array (Action) of Float;
      package State_Values is new Ada.Containers.Ordered_Maps
         (Key_Type => Natural, Element_Type => Action_Values);
      type Q_Table is record  
         Scores : State_Values.Map;
      end record;
end Q_Learning;