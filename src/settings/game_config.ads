-- =====================================================
-- = All of the Game configuration is placed here
-- =====================================================

package Game_Config is

   -- ===================== [ WORLD ] =======================
   Grid_Rows : constant Positive := 12;
   Grid_Columns : constant Positive := 12;

   Start_Row : constant Positive := 5;
   Start_Column : constant Positive := 5;

   type Map_Source is (Fixed_Layout, Generated);
   Map_Mode : constant Map_Source := Generated;

   -- ================ [ Map Generation ] ==========================

   Map_Seed : constant Natural := 10;
   Rock_Count : constant Natural := 2;
   Food_Count : constant Natural := 3;
   Food_Regrow_Days : constant Positive := 5;
   type Layout_Rows is array (1 .. Grid_Rows) of String(1 .. Grid_Columns);

   -- The map. One String per row, one character per Tile
   --    . ground       # rock      F food
   -- It must have the exactly size defined in Rows and Colums
   Layout : constant Layout_Rows := (others => (others => '.'));

   pragma Compile_Time_Error
      (Start_Row > Grid_Rows or else Start_Column > Grid_Columns,
         "Start position is outside the Grid");

   pragma Compile_Time_Error
      (Rock_Count + Food_Count > Grid_Rows * Grid_Columns - 5,
         "Too many rocks and food for the free tiles of the map");

   pragma Compile_Time_Error
      (Map_Mode = Fixed_Layout and then Layout'Size < Layout_Rows'Size,
         "Fixed Layout does not have the same size setted in grid");

   -- =============== [ Survival Rules ] ====================

   Survival_Days : constant Positive := 100; -- Days to survive in order to win
   Ticks_Per_Day : constant Positive := 24;  -- Decisions per Day (This simulates 24 Hours)

   Hunger_Per_Day : constant Natural := 50; -- Hunger level added at the end of the day
   Hunger_Relief  : constant Natural := 50; -- removed X from Hunger when eated
   Fatal_Hunger   : constant Natural := 100; -- The player dies when this level is reached
   Hunger_Bands   : constant Positive := 5; -- The Food goes from 0 - 100. But only the /10 will be stored in Table

   Initial_Food   : constant Positive := 20; -- Rations of Food at the start of the Game (Or Episode)
   Food_Capacity  : constant Positive := 50; -- Limit of food the player can carries
   Rations_Per_Pickup   : constant Positive := 8; -- Gained by collecting food

   pragma Compile_Time_Error
      (Initial_Food > Food_Capacity,
      "Initial Food cannot be bigger than Food capacity");

   -- =========================== [ REWARDS] =======================================
   -- I belive I will set a separeted file for rewards in future
   -- Because here is the raw rewards, and not a logic 
   -- I belive I will place functions that refers to the reward logic in future ( dont know if its a good idea )

   Reward_Death : constant Integer := -100;
   Reward_Goal  : constant Integer :=  100;
   Reward_Day   : constant Integer :=    0;
   Reward_Pickup: constant Integer :=    5;
   Reward_Good_Meal  : constant Integer := 1;
   Reward_Wasted_Meal : constant Integer := -1;

   -- ========================= [ Q Learning ] ====================================
   -- |           Q(s, a) <- Q(s,a) + α[R + γ*max(Q(s',a)) - Q(s,a)]              |

   Learning_Rate : constant Float := 0.1;             -- α (alpha)
   Discount      : constant Float := 0.99;            -- γ (gamma)

   Initial_Exploration_Rate : constant Float := 0.2;
   Final_Exploration_Rate   : constant Float := 0.005;

   -- ============================== [ Experiment ] ================================

   Training_Episodes : constant Positive := 1_000;
   Seed              : constant Integer := 23;

   Report_Interval   : constant Positive := 100; -- A report will be displayed after X Episodes
  
   -- ============================== [ CSV REPORT] ===================================

   Results_Directory : constant String := "results";
end Game_Config;