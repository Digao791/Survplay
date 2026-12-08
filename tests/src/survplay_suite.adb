with AUnit.Simple_Test_Cases; use AUnit.Simple_Test_Cases;
with AUnit.Test_Suites;       use AUnit.Test_Suites;
with Grid_Tests;
with Survival_Tests;
with Experience_Tests;
with Q_Learning_Tests;

package body Survplay_Suite is

   function Suite return Access_Test_Suite is
      Result : constant Access_Test_Suite := new Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Grid_Tests.Test));
      Result.Add_Test (Test_Case_Access'(new Survival_Tests.Test));
      Result.Add_Test (Test_Case_Access'(new Experience_Tests.Test));
      Result.Add_Test (Test_Case_Access'(new Q_Learning_Tests.Test));
      return Result;
   end Suite;

end Survplay_Suite;
