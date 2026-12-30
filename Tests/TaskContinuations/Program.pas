// Positive regression for a shared task. The third registration used to put
// an array in the callback list, so completion sent DoRun to NSMutableArray.
// Check the single slot, promotion to a list, appending and late registration.
namespace TaskContinuationTests;

type
  Program = class
  private
    class method Check(aCount: Integer; aFault: Boolean): Integer;
    begin
      var lSource := new TaskCompletionSource<Integer>;
      var lTask: Task := lSource.Task;
      var lFirst := 0;
      var lSecond := 0;
      var lThird := 0;
      var lLate := 0;
      var lOne := lTask.ContinueWith(t -> begin
        inc(lFirst);
        var lNested := t.ContinueWith(u -> begin inc(lLate); end);
        if not lNested.IsCompleted or lNested.IsFaulted then
          lLate := -1;
      end);
      var lTwo: Task := nil;
      var lThree: Task := nil;
      if aCount >= 2 then
        lTwo := lSource.Task.ContinueWith(t -> begin inc(lSecond); end);
      if aCount >= 3 then
        lThree := lTask.ContinueWith(t -> begin inc(lThird); end);
      if lTask.IsCompleted or (lFirst + lSecond + lThird + lLate <> 0) then exit 1;

      if aFault then
        lSource.SetException(new Foundation.NSException withName(Foundation.NSInvalidArgumentException) reason('Test fault') userInfo(nil))
      else begin
        // A waiter can observe the result before all callbacks have run.
        // Wait for the thread dispatching those callbacks to finish as well.
        var lWorker := Task.Run(-> begin lSource.SetResult(42); end);
        if not lWorker.Wait(5000) then exit 2;
        if lWorker.IsFaulted then begin
          writeLn(lWorker.Exception.reason);
          exit 2;
        end;
      end;
      if not lTask.IsCompleted or (lTask.IsFaulted <> aFault) then exit 3;
      if not aFault and (lSource.Task.Result <> 42) then exit 4;
      if not lOne.IsCompleted or lOne.IsFaulted or (lFirst <> 1) or (lLate <> 1) then exit 5;
      if (aCount >= 2) and (not assigned(lTwo) or not lTwo.IsCompleted or lTwo.IsFaulted or (lSecond <> 1)) then exit 6;
      if (aCount >= 3) and (not assigned(lThree) or not lThree.IsCompleted or lThree.IsFaulted or (lThird <> 1)) then exit 7;
      exit 0;
    end;

  public
    class method Main: Integer;
    begin
      for i: Integer := 1 to 3 do begin
        var lError := Check(i, false);
        if lError <> 0 then exit 10 * i + lError;
      end;
      exit Check(3, true);
    end;
  end;

end.
