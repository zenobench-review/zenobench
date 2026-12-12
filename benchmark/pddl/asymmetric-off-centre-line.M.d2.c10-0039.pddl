(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 person10 person11 person12 person13 person14 person15 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 3)
         (= (citythreat city2) 10)
         (= (citythreat city3) 10)
         (= (citythreat city4) 2)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 169)
         (route city0 city1)
         (= (timeTerre city1 city0) 169)
         (route city1 city0)
         (= (timeTerre city5 city1) 242)
         (route city5 city1)
         (= (timeTerre city1 city5) 242)
         (route city1 city5)
         (= (timeTerre city1 city2) 404)
         (route city1 city2)
         (= (timeTerre city1 city3) 372)
         (route city1 city3)
         (= (timeTerre city1 city4) 52)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 286)
         (route city0 city2)
         (= (timeTerre city2 city0) 286)
         (route city2 city0)
         (= (timeTerre city5 city2) 334)
         (route city5 city2)
         (= (timeTerre city2 city5) 334)
         (route city2 city5)
         (= (timeTerre city2 city1) 404)
         (route city2 city1)
         (= (timeTerre city2 city3) 32)
         (route city2 city3)
         (= (timeTerre city2 city4) 352)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 256)
         (route city0 city3)
         (= (timeTerre city3 city0) 256)
         (route city3 city0)
         (= (timeTerre city5 city3) 309)
         (route city5 city3)
         (= (timeTerre city3 city5) 309)
         (route city3 city5)
         (= (timeTerre city3 city1) 372)
         (route city3 city1)
         (= (timeTerre city3 city2) 32)
         (route city3 city2)
         (= (timeTerre city3 city4) 320)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 131)
         (route city0 city4)
         (= (timeTerre city4 city0) 131)
         (route city4 city0)
         (= (timeTerre city5 city4) 217)
         (route city5 city4)
         (= (timeTerre city4 city5) 217)
         (route city4 city5)
         (= (timeTerre city4 city1) 52)
         (route city4 city1)
         (= (timeTerre city4 city2) 352)
         (route city4 city2)
         (= (timeTerre city4 city3) 320)
         (route city4 city3)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (at plane4 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         (libre plane4)
         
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
         (at person10 city0)
         (at person11 city0)
         (at person12 city0)
         (at person13 city0)
         (at person14 city0)
         (at person15 city0)
         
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
         (at person10 city5)
         (at person11 city5)
         (at person12 city5)
         (at person13 city5)
         (at person14 city5)
         (at person15 city5)
         (at plane1 city5)
         (at plane2 city5)
         (at plane3 city5)
         (at plane4 city5)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 169 286 256 131 
; Durations (C_G side) : 
; 242 334 309 217 
; Costs : 
; 3 10 10 2 
; Central flights : 
; 0 404 372 52 
; 404 0 32 352 
; 372 32 0 320 
; 52 352 320 0 