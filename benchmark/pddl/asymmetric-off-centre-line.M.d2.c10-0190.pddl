(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 5)
         (= (citythreat city2) 4)
         (= (citythreat city3) 3)
         (= (citythreat city4) 1)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 108)
         (route city0 city1)
         (= (timeTerre city1 city0) 108)
         (route city1 city0)
         (= (timeTerre city5 city1) 204)
         (route city5 city1)
         (= (timeTerre city1 city5) 204)
         (route city1 city5)
         (= (timeTerre city1 city2) 143)
         (route city1 city2)
         (= (timeTerre city1 city3) 275)
         (route city1 city3)
         (= (timeTerre city1 city4) 199)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 209)
         (route city0 city2)
         (= (timeTerre city2 city0) 209)
         (route city2 city0)
         (= (timeTerre city5 city2) 272)
         (route city5 city2)
         (= (timeTerre city2 city5) 272)
         (route city2 city5)
         (= (timeTerre city2 city1) 143)
         (route city2 city1)
         (= (timeTerre city2 city3) 418)
         (route city2 city3)
         (= (timeTerre city2 city4) 56)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 254)
         (route city0 city3)
         (= (timeTerre city3 city0) 254)
         (route city3 city0)
         (= (timeTerre city5 city3) 308)
         (route city5 city3)
         (= (timeTerre city3 city5) 308)
         (route city3 city5)
         (= (timeTerre city3 city1) 275)
         (route city3 city1)
         (= (timeTerre city3 city2) 418)
         (route city3 city2)
         (= (timeTerre city3 city4) 474)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 260)
         (route city0 city4)
         (= (timeTerre city4 city0) 260)
         (route city4 city0)
         (= (timeTerre city5 city4) 312)
         (route city5 city4)
         (= (timeTerre city4 city5) 312)
         (route city4 city5)
         (= (timeTerre city4 city1) 199)
         (route city4 city1)
         (= (timeTerre city4 city2) 56)
         (route city4 city2)
         (= (timeTerre city4 city3) 474)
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
         (at person7 city0)
         (at person8 city0)
         (at person9 city0)
         
)
(:goal (and 
         (at person1 city5)
         (at person2 city5)
         (at person3 city5)
         (at person4 city5)
         (at person5 city5)
         (at person6 city5)
         (at person7 city5)
         (at person8 city5)
         (at person9 city5)
         (at plane1 city5)
         (at plane2 city5)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 108 209 254 260 
; Durations (C_G side) : 
; 204 272 308 312 
; Costs : 
; 5 4 3 1 
; Central flights : 
; 0 143 275 199 
; 143 0 418 56 
; 275 418 0 474 
; 199 56 474 0 