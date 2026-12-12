(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 - aircraft
            person1 person2 person3 person4 person5 person6 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 247)
         (= (citythreat city2) 644)
         (= (citythreat city3) 726)
         (= (citythreat city4) 847)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 359)
         (route city0 city1)
         (= (timeTerre city1 city0) 359)
         (route city1 city0)
         (= (timeTerre city5 city1) 359)
         (route city5 city1)
         (= (timeTerre city1 city5) 359)
         (route city1 city5)
         (= (timeTerre city1 city2) 35)
         (route city1 city2)
         (= (timeTerre city1 city3) 298)
         (route city1 city3)
         (= (timeTerre city1 city4) 47)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 326)
         (route city0 city2)
         (= (timeTerre city2 city0) 326)
         (route city2 city0)
         (= (timeTerre city5 city2) 326)
         (route city5 city2)
         (= (timeTerre city2 city5) 326)
         (route city2 city5)
         (= (timeTerre city2 city1) 35)
         (route city2 city1)
         (= (timeTerre city2 city3) 263)
         (route city2 city3)
         (= (timeTerre city2 city4) 12)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 110)
         (route city0 city3)
         (= (timeTerre city3 city0) 110)
         (route city3 city0)
         (= (timeTerre city5 city3) 110)
         (route city5 city3)
         (= (timeTerre city3 city5) 110)
         (route city3 city5)
         (= (timeTerre city3 city1) 298)
         (route city3 city1)
         (= (timeTerre city3 city2) 263)
         (route city3 city2)
         (= (timeTerre city3 city4) 251)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 314)
         (route city0 city4)
         (= (timeTerre city4 city0) 314)
         (route city4 city0)
         (= (timeTerre city5 city4) 314)
         (route city5 city4)
         (= (timeTerre city4 city5) 314)
         (route city4 city5)
         (= (timeTerre city4 city1) 47)
         (route city4 city1)
         (= (timeTerre city4 city2) 12)
         (route city4 city2)
         (= (timeTerre city4 city3) 251)
         (route city4 city3)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (libre plane1)
         (libre plane2)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         
)
(:goal (and 
         (at person1 city5)
         (at person2 city5)
         (at person3 city5)
         (at person4 city5)
         (at person5 city5)
         (at person6 city5)
         (at plane1 city5)
         (at plane2 city5)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations : 
; 359 326 110 314 
; Costs : 
; 247 644 726 847 
; Central flights : 
; 0 35 298 47 
; 35 0 263 12 
; 298 263 0 251 
; 47 12 251 0 