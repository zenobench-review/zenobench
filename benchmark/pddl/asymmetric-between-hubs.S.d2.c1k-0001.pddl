(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 835)
         (= (citythreat city2) 792)
         (= (citythreat city3) 874)
         (= (citythreat city4) 199)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 199)
         (route city0 city1)
         (= (timeTerre city1 city0) 199)
         (route city1 city0)
         (= (timeTerre city5 city1) 176)
         (route city5 city1)
         (= (timeTerre city1 city5) 176)
         (route city1 city5)
         (= (timeTerre city1 city2) 61)
         (route city1 city2)
         (= (timeTerre city1 city3) 225)
         (route city1 city3)
         (= (timeTerre city1 city4) 180)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 159)
         (route city0 city2)
         (= (timeTerre city2 city0) 159)
         (route city2 city0)
         (= (timeTerre city5 city2) 159)
         (route city5 city2)
         (= (timeTerre city2 city5) 159)
         (route city2 city5)
         (= (timeTerre city2 city1) 61)
         (route city2 city1)
         (= (timeTerre city2 city3) 165)
         (route city2 city3)
         (= (timeTerre city2 city4) 122)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 174)
         (route city0 city3)
         (= (timeTerre city3 city0) 174)
         (route city3 city0)
         (= (timeTerre city5 city3) 200)
         (route city5 city3)
         (= (timeTerre city3 city5) 200)
         (route city3 city5)
         (= (timeTerre city3 city1) 225)
         (route city3 city1)
         (= (timeTerre city3 city2) 165)
         (route city3 city2)
         (= (timeTerre city3 city4) 52)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 177)
         (route city0 city4)
         (= (timeTerre city4 city0) 177)
         (route city4 city0)
         (= (timeTerre city5 city4) 153)
         (route city5 city4)
         (= (timeTerre city4 city5) 153)
         (route city4 city5)
         (= (timeTerre city4 city1) 180)
         (route city4 city1)
         (= (timeTerre city4 city2) 122)
         (route city4 city2)
         (= (timeTerre city4 city3) 52)
         (route city4 city3)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         
)
(:goal (and 
         (at person1 city5)
         (at person2 city5)
         (at person3 city5)
         (at plane1 city5)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 199 159 174 177 
; Durations (C_G side) : 
; 176 159 200 153 
; Costs : 
; 835 792 874 199 
; Central flights : 
; 0 61 225 180 
; 61 0 165 122 
; 225 165 0 52 
; 180 122 52 0 