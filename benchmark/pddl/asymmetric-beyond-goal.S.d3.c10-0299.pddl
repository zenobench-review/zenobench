(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 plane5 - aircraft
            person1 person2 person3 person4 person5 person6 person7 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 6)
         (= (citythreat city2) 3)
         (= (citythreat city3) 3)
         (= (citythreat city4) 2)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 3843)
         (route city0 city1)
         (= (timeTerre city1 city0) 3843)
         (route city1 city0)
         (= (timeTerre city5 city1) 1896)
         (route city5 city1)
         (= (timeTerre city1 city5) 1896)
         (route city1 city5)
         (= (timeTerre city1 city2) 1337)
         (route city1 city2)
         (= (timeTerre city1 city3) 1096)
         (route city1 city3)
         (= (timeTerre city1 city4) 1115)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 3461)
         (route city0 city2)
         (= (timeTerre city2 city0) 3461)
         (route city2 city0)
         (= (timeTerre city5 city2) 1546)
         (route city5 city2)
         (= (timeTerre city2 city5) 1546)
         (route city2 city5)
         (= (timeTerre city2 city1) 1337)
         (route city2 city1)
         (= (timeTerre city2 city3) 418)
         (route city2 city3)
         (= (timeTerre city2 city4) 632)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 3805)
         (route city0 city3)
         (= (timeTerre city3 city0) 3805)
         (route city3 city0)
         (= (timeTerre city5 city3) 1838)
         (route city5 city3)
         (= (timeTerre city3 city5) 1838)
         (route city3 city5)
         (= (timeTerre city3 city1) 1096)
         (route city3 city1)
         (= (timeTerre city3 city2) 418)
         (route city3 city2)
         (= (timeTerre city3 city4) 833)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 3006)
         (route city0 city4)
         (= (timeTerre city4 city0) 3006)
         (route city4 city0)
         (= (timeTerre city5 city4) 1015)
         (route city5 city4)
         (= (timeTerre city4 city5) 1015)
         (route city4 city5)
         (= (timeTerre city4 city1) 1115)
         (route city4 city1)
         (= (timeTerre city4 city2) 632)
         (route city4 city2)
         (= (timeTerre city4 city3) 833)
         (route city4 city3)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (at plane4 city0)
         (at plane5 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         (libre plane4)
         (libre plane5)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         (at person7 city0)
         
)
(:goal (and 
         (at person1 city5)
         (at person2 city5)
         (at person3 city5)
         (at person4 city5)
         (at person5 city5)
         (at person6 city5)
         (at person7 city5)
         (at plane1 city5)
         (at plane2 city5)
         (at plane3 city5)
         (at plane4 city5)
         (at plane5 city5)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 3843 3461 3805 3006 
; Durations (C_G side) : 
; 1896 1546 1838 1015 
; Costs : 
; 6 3 3 2 
; Central flights : 
; 0 1337 1096 1115 
; 1337 0 418 632 
; 1096 418 0 833 
; 1115 632 833 0 